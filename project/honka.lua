-- honka.lua —— 排版辅助函数
--
-- 全书共用的部分：
--   1. 页码：阿拉伯数字转成逐位汉数字，并按从右往左的读序倒排。
--   2. 版框：按给定尺寸生成 PDF 绘图指令（外粗线、内细线、四角斜接、段间线）。
--   3. 傍点、均等割り。
-- 各版面自己的 Lua 代码放在 layouts/ 下（如正文的柱在 layouts/body.lua）。

honka = honka or {}

-- 页码：556 → “六五五”。原书横排页码从右往左读，所以逐位倒排
local kanji_digit = {
  [0] = "〇", "一", "二", "三", "四", "五", "六", "七", "八", "九",
}
function honka.nombre(n)
  local s = tostring(n)
  local t = {}
  for i = #s, 1, -1 do
    t[#t + 1] = kanji_digit[tonumber(s:sub(i, i))]
  end
  tex.sprint(-2, table.concat(t))
end

-- 框线的 PDF 绘图指令
--   原点：框外缘左上角；y 轴向上，所以往下画用负值
--   w, h   ：框外缘的宽和高
--   t1     ：外粗线粗细
--   gap    ：外粗线与内细线之间的空隙
--   t3     ：内细线、段间线、四角斜线的粗细；为 0 时只画外粗线（单线框）
--   rules  ：段间线距框外缘顶边的距离（逗号分隔）
-- 所有长度单位都是 sp
local sp2bp = 72 / 72.27 / 65536
local function bp(x)
  return string.format("%.3f", x * sp2bp)
end

function honka.frame_literal(w, h, t1, gap, t3, rules)
  local d = t1 + gap + t3 / 2 -- 内细线中心线到外缘的距离
  local p = {}
  p[#p + 1] = "q 0 g 0 G 0 J 0 j"
  -- 外粗线：外矩形与内矩形之间的环带，用奇偶规则填充
  p[#p + 1] = string.format("0 %s %s %s re %s %s %s %s re f*",
    bp(-h), bp(w), bp(h),
    bp(t1), bp(-h + t1), bp(w - 2 * t1), bp(h - 2 * t1))
  if t3 > 0 then
    -- 内细线
    p[#p + 1] = string.format("%s w %s %s %s %s re S",
      bp(t3), bp(d), bp(-h + d), bp(w - 2 * d), bp(h - 2 * d))
    -- 四角斜接线（额缘罫的“留め”）
    p[#p + 1] = string.format("0 0 m %s %s l S", bp(d), bp(-d))
    p[#p + 1] = string.format("%s 0 m %s %s l S", bp(w), bp(w - d), bp(-d))
    p[#p + 1] = string.format("0 %s m %s %s l S", bp(-h), bp(d), bp(-h + d))
    p[#p + 1] = string.format("%s %s m %s %s l S", bp(w), bp(-h), bp(w - d), bp(-h + d))
    -- 段间线：两端接到内细线
    for y in string.gmatch(rules or "", "[^,]+") do
      local yy = tonumber(y)
      p[#p + 1] = string.format("%s %s m %s %s l S", bp(d), bp(-yy), bp(w - d), bp(-yy))
    end
  end
  p[#p + 1] = "Q"
  return table.concat(p, " ")
end

-- 傍点：逐字加 ruby（luatexja-ruby 的 | 分组写法，每组一个字）
function honka.kenten(s, mark)
  mark = (mark and mark ~= "") and mark or "﹅"
  local base, dots = {}, {}
  for _, c in utf8.codes(s) do
    base[#base + 1] = utf8.char(c)
    dots[#dots + 1] = mark
  end
  tex.sprint("\\ltjruby{" .. table.concat(base, "|") .. "}{" .. table.concat(dots, "|") .. "}")
end

-- 均等割り：字与字之间插 \hfill，由外面的定宽盒子摊开；
-- mark 非空时每字加一个傍点
function honka.spread(s, mark)
  local t = {}
  for _, c in utf8.codes(s) do
    local ch = utf8.char(c)
    if mark and mark ~= "" then
      t[#t + 1] = "\\ltjruby{" .. ch .. "}{" .. mark .. "}"
    else
      t[#t + 1] = ch
    end
  end
  tex.sprint(table.concat(t, "\\hfill "))
end

return honka
