-- content/index-dummy.lua —— 索引的假条目，只为把索引版面填满
--
-- 读音和表记都是随机拼的，没有意思；页码按顺序均匀分配，也是假的。
-- 用法（在 content/index.tex 里）：
--   \directlua{dofile("content/index-dummy.lua")}
--   \directlua{honka_idx_dummy("あ", 条数, 起始页, 结束页)}
-- 有了真的索引内容后，删掉这个文件和 content/index.tex 里调用它的几行。

-- 固定种子的线性同余，保证每次编译结果相同
local seed = 20261204
local function rand(n)
  seed = (seed * 1103515245 + 12345) % 2147483648
  return seed % n + 1
end

local kana = {
  "あ", "い", "う", "え", "お", "か", "き", "く", "け", "こ",
  "さ", "し", "す", "せ", "そ", "た", "ち", "つ", "て", "と",
  "な", "に", "ぬ", "ね", "の", "は", "ひ", "ふ", "へ", "ほ",
  "ま", "み", "む", "め", "も", "や", "ゆ", "よ", "ら", "り",
  "る", "れ", "ろ", "わ", "ん", "が", "ぎ", "ぐ", "げ", "ご",
  "じ", "ず", "ぜ", "ぞ", "だ", "ど", "ば", "び", "ぶ", "べ",
}

local kanji = {
  "佛", "法", "僧", "經", "論", "戒", "定", "慧", "心", "性",
  "相", "空", "有", "因", "果", "業", "報", "道", "場", "寺",
  "院", "聖", "人", "天", "地", "王", "宗", "義", "門", "本",
  "化", "迹", "妙", "蓮", "華", "乘", "一", "實", "權", "菩",
  "薩", "羅", "漢", "衆", "生", "死", "淨", "土", "念", "題",
  "目", "祖", "師", "傳", "記", "書", "鈔", "章", "疏", "文",
  "句", "玄", "觀", "止", "信", "解", "行", "證", "智", "身",
}

function honka_idx_dummy(head, n, p0, p1)
  local items = {}
  for i = 1, n do
    local y = head
    for _ = 1, rand(5) do y = y .. kana[rand(#kana)] end
    local k = ""
    for _ = 1, rand(4) + 1 do k = k .. kanji[rand(#kanji)] end
    items[i] = { y = y, k = k, style = rand(10) }
  end
  -- 按读音排序。平假名的码位顺序大致就是五十音顺
  table.sort(items, function(a, b) return a.y < b.y end)
  for i, it in ipairs(items) do
    local page = p0 + math.floor((p1 - p0) * (i - 1) / n)
    local show
    if it.style <= 6 then
      show = it.k
    elseif it.style <= 9 then
      show = it.y .. "〔" .. it.k .. "〕"
    else
      show = it.y
    end
    tex.sprint(string.format("\\idxp[%s]{%s}{}{%d}", show, it.y, page))
  end
end
