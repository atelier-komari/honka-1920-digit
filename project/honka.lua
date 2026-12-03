-- honka.lua —— 排版辅助函数
--
-- 负责三件事：
--   1. 柱（每段框外的检索用假名）：给每个条目分配编号，排版时把编号写进
--      属性 honka@entryattr；output routine 收到一段后扫描其中的字形，
--      按出现顺序取出条目编号，换成“柱用键”。
--   2. 框线：按给定尺寸生成 PDF 绘图指令（外粗线、内细线、四角斜接、段间线）。
--   3. 页码：阿拉伯数字转成逐位汉数字，并按从右往左的读序倒排。

honka = honka or {}

local glyph_id = node.id("glyph")
local hlist_id = node.id("hlist")
local vlist_id = node.id("vlist")

local entry_attr = luatexbase.attributes["honka@entryattr"]

-- 条目编号 -> 柱用键
local keys = {}
-- 段号（1..3）-> 该段的柱用键列表
local hashira = {}

-- 柱里的拗音、促音等小字一律写成大字（扫描图：えしゃ → えしや）
local small2large = {
  ["ぁ"] = "あ", ["ぃ"] = "い", ["ぅ"] = "う", ["ぇ"] = "え", ["ぉ"] = "お",
  ["っ"] = "つ", ["ゃ"] = "や", ["ゅ"] = "ゆ", ["ょ"] = "よ", ["ゎ"] = "わ",
  ["ァ"] = "ア", ["ィ"] = "イ", ["ゥ"] = "ウ", ["ェ"] = "エ", ["ォ"] = "オ",
  ["ッ"] = "ツ", ["ャ"] = "ヤ", ["ュ"] = "ユ", ["ョ"] = "ヨ", ["ヮ"] = "ワ",
}

-- 不计入柱用键的字符
local skip = { [" "] = true, ["　"] = true, ["・"] = true }

-- 从读音取前 n 个假名作为柱用键（默认 3 个）
function honka.hashira_key(yomi, n)
  n = n or 3
  local out = {}
  for _, c in utf8.codes(yomi) do
    if #out >= n then break end
    local ch = utf8.char(c)
    if not skip[ch] then
      out[#out + 1] = small2large[ch] or ch
    end
  end
  return table.concat(out)
end

-- 登记一个新条目，返回编号。key 非空时直接用作柱用键（处理特殊读音）
function honka.new_entry(yomi, key)
  local id = #keys + 1
  if key and key ~= "" then
    keys[id] = key
  else
    keys[id] = honka.hashira_key(yomi)
  end
  return id
end

-- 递归遍历盒子，按出现顺序收集带条目属性的字形
local function collect(head, seen, order)
  for n in node.traverse(head) do
    local id = n.id
    if id == hlist_id or id == vlist_id then
      collect(n.head, seen, order)
    elseif id == glyph_id then
      local v = node.has_attribute(n, entry_attr)
      if v and v > 0 and not seen[v] then
        seen[v] = true
        order[#order + 1] = v
      end
    end
  end
end

-- output routine 调用：扫描盒子 boxnum，记下第 slot 段的柱用键（去重）
function honka.collect_hashira(boxnum, slot)
  local b = tex.getbox(boxnum)
  local order, seen = {}, {}
  if b then
    collect(b.head, seen, order)
  end
  local words, used = {}, {}
  for _, id in ipairs(order) do
    local k = keys[id]
    if k and not used[k] then
      used[k] = true
      words[#words + 1] = k
    end
  end
  hashira[slot] = words
end

-- @ 当字母用的 catcode 表（output routine 里 @ 不是字母）
local atletter = luatexbase.registernumber("catcodetable@atletter")

-- 输出第 slot 段的柱：键与键之间插入 \honka@hashirasep
function honka.print_hashira(slot)
  local words = hashira[slot] or {}
  for i, w in ipairs(words) do
    if i > 1 then
      tex.sprint(atletter, "\\honka@hashirasep ")
    end
    tex.sprint(-2, w)
  end
end

function honka.clear_hashira()
  hashira = {}
end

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
--   t3     ：内细线、段间线、四角斜线的粗细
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

return honka
