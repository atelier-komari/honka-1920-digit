-- layouts/body.lua —— 正文版面的柱
--
-- 柱是每段框外的检索用假名。做法：
--   给每个条目分配编号，排版时把编号写进属性 honka@entryattr；
--   output routine 收到一段后扫描其中的字形，按出现顺序取出条目编号，
--   换成“柱用键”，去重后记下；拼页时输出。
-- 由 layouts/body.tex 载入，函数挂在 honka.lua 建好的 honka 表上。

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
