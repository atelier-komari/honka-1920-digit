-- layouts/body.lua —— 正文版面的柱
--
-- 柱是每段框外的检索用假名。做法：
--   给每个条目分配编号，排版时把编号写进属性 honka@entryattr；
--   output routine 收到一段后扫描其中的字形，按出现顺序取出条目编号，
--   换成“柱用键”，去重后记下；拼页时输出。
-- 扫描和柱用键的算法是共用的，在 honka.lua 里。
-- 由 layouts/body.tex 载入，函数挂在 honka.lua 建好的 honka 表上。

-- 条目编号 -> 柱用键
local keys = {}
-- 段号（1..3）-> 该段的柱用键列表
local hashira = {}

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

-- output routine 调用：扫描盒子 boxnum，记下第 slot 段的柱用键（去重）
function honka.collect_hashira(boxnum, slot)
  local words, used = {}, {}
  for _, id in ipairs(honka.collect_attr(boxnum, "honka@entryattr")) do
    local k = keys[id]
    if k and not used[k] then
      used[k] = true
      words[#words + 1] = k
    end
  end
  hashira[slot] = words
end

-- 输出第 slot 段的柱：键与键之间插入 \honka@hashirasep
function honka.print_hashira(slot)
  local words = hashira[slot] or {}
  for i, w in ipairs(words) do
    if i > 1 then
      tex.sprint(honka.atletter, "\\honka@hashirasep ")
    end
    tex.sprint(-2, w)
  end
end

function honka.clear_hashira()
  hashira = {}
end
