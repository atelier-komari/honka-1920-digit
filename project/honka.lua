-- honka.lua —— 排版辅助函数
--
-- 全书共用的部分：
--   1. 页码：阿拉伯数字转成逐位汉数字（横排页码倒排，竖排的不倒排）。
--   2. 版框：按给定尺寸生成 PDF 绘图指令（外粗线、内细线、四角斜接、段间线）。
--   3. 傍点、均等割り。
--   4. 按属性收集盒子里的字形：柱（正文、索引）和锚点都用它。
--   5. 柱用键：读音取前 3 个假名，小字改大字。
--   6. 锚点：跨版面引用。记下某个键第一次出现在哪一页、哪一栏，写进 .aux。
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

-- 竖排里的数字：102 → “一〇二”，逐位、不倒排（索引里的页码就是这样）
function honka.kanjinum(n)
  local s = tostring(n)
  local t = {}
  for i = 1, #s do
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

-- 一条直线的 PDF 绘图指令：从当前点画到 (dx, -dy)，粗 t。单位 sp
function honka.line_literal(dx, dy, t)
  return string.format("q 0 G 0 J %s w 0 0 m %s %s l S Q", bp(t), bp(dx), bp(-dy))
end

-- ------------------------------------------------------------------
-- 按属性收集字形
-- ------------------------------------------------------------------
local glyph_id = node.id("glyph")
local hlist_id = node.id("hlist")
local vlist_id = node.id("vlist")

local function collect(head, attr, seen, order)
  for n in node.traverse(head) do
    local id = n.id
    if id == hlist_id or id == vlist_id then
      collect(n.head, attr, seen, order)
    elseif id == glyph_id then
      local v = node.has_attribute(n, attr)
      if v and v > 0 and not seen[v] then
        seen[v] = true
        order[#order + 1] = v
      end
    end
  end
end

-- 递归遍历盒子 boxnum，按出现顺序返回字形上属性 attrname 的值（去重）
function honka.collect_attr(boxnum, attrname)
  local attr = luatexbase.attributes[attrname]
  local order, seen = {}, {}
  local b = tex.getbox(boxnum)
  if b and attr then
    collect(b.head, attr, seen, order)
  end
  return order
end

-- ------------------------------------------------------------------
-- 柱用键
-- ------------------------------------------------------------------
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

-- ------------------------------------------------------------------
-- 锚点（跨版面引用）
--   \honka@anchor{键} 给属性 honka@anchorattr 赋一个新编号，此后的字形都带着它。
--   output routine 每收到一栏就扫描一次，键第一次出现时，
--   把“键、页码、栏号、版面名”写进 .aux；下一遍编译时由 \honkaref 等读出。
-- ------------------------------------------------------------------
local anchor_keys = {}  -- 编号 -> 键
local anchor_ids = {}   -- 键 -> 编号（查重）
local anchor_done = {}  -- 键 -> true：位置已写出

-- @ 当字母用的 catcode 表（output routine 里 @ 不是字母）
local atletter = luatexbase.registernumber("catcodetable@atletter")
honka.atletter = atletter

-- 表记的纯文字：去掉 ruby 命令的ルビ（只留亲字）、其他命令、花括号，
-- 以及逐字ルビ的分隔符（反斜杠加竖线）。逐字ルビ的“維摩”得到的也是“維摩”
function honka.plain(s)
  s = s:gsub("\\ruby%s*{([^{}]*)}%s*{[^{}]*}", "%1")
  s = s:gsub("\\%a+%s*", "")
  s = s:gsub("[{}|\\]", "")
  return s
end

-- 条目的锚点键：“读音|表记”。正文里同音的条目不少（えしょー：會昌、依正），
-- 只用读音会撞键
function honka.entry_key(yomi, hyoki)
  return yomi .. "|" .. honka.plain(hyoki or "")
end

function honka.new_anchor(key)
  if anchor_ids[key] then
    texio.write_nl("Package honka Warning: anchor key `" .. key
      .. "' is used twice; the first one wins.")
  end
  local id = #anchor_keys + 1
  anchor_keys[id] = key
  anchor_ids[key] = anchor_ids[key] or id
  return id
end

-- output routine 调用：扫描盒子 boxnum，写出新出现的锚点
function honka.scan_anchors(boxnum, page, col, layout)
  if #anchor_keys == 0 then return end
  for _, id in ipairs(honka.collect_attr(boxnum, "honka@anchorattr")) do
    local key = anchor_keys[id]
    if key and anchor_ids[key] == id and not anchor_done[key] then
      anchor_done[key] = true
      tex.sprint(atletter, "\\honka@writeanchor{")
      tex.sprint(-2, key)
      tex.sprint(atletter, "}{" .. page .. "}{" .. col .. "}{" .. layout .. "}")
    end
  end
end

return honka
