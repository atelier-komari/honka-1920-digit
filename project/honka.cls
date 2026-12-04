% honka.cls —— 《本化聖典大辭林》（大正九年版）复刻排版类
%
% 本类只放全书共用的部分：
%   纸张与基本网格、字体、output routine、版面切换、版框、页码、
%   拼页用的定位命令、傍点等通用标记。
% 各类版面（封面、前言、正文……）各占 layouts/ 下的一个文件，
% 在导言区用 \honkaloadlayouts 读入，在正文里用 \honkalayout 切换。
% 版面要提供哪些宏，见下面“版面接口”一节和 docs/实现.md。
%
% 引擎：LuaLaTeX（LuaTeX-ja）。
\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{honka}[2026/12/03 v0.2 draft]

\RequirePackage{iftex}
\RequireLuaTeX

% ------------------------------------------------------------------
% 基本网格 = 正文网格
%   纸张暂定 JIS B5（182mm × 257mm），接近原书 26～27cm 的开本。
%   和文字号 9.5pt；行距 1.65 字；一段 25 行 × 20 字。
%   版框的大小由这个网格推出（见 \honka@setdimens），全书共用。
% ------------------------------------------------------------------
\LoadClass[
  tate,
  paper={182mm,257mm},
  fontsize=9.5pt,
  jafontsize=9.5pt,
  line_length=20zw,
  number_of_lines=25,
  baselineskip=1.65zw,
  % 以下两项只为让 jlreq 算出版心，实际页面由各版面自己拼
  foot_space=20mm,
  gutter=15mm,
]{jlreq}

% ------------------------------------------------------------------
% 字体
%   原书各级字号的铅字字样不同，所以字体按用途分组，每组一个名字；
%   版面里用 \honkafont{组名} 切换。用哪套字体只在这一节定，各组可以来自不同的地方：
%     main          正文（主条目）  しっぽり明朝 B1 SemiBold   fontdasu，构建镜像时下载
%     heavy         柱、标题        しっぽり明朝 B1 ExtraBold  同上
%     prefacelarge  前言大字        原ノ味明朝 Medium          TeX Live 自带
%     prefacesmall  前言小字        IPAex 明朝                 TeX Live 自带
%     index         索引            暂与 main 相同
%   prefacelarge、prefacesmall 是占位，只为把“一种用途一种字体”的结构搭起来。
%   这两组的竖排 JFM 换成 honka-reigenv（jfm-honka-reigenv.lua）：“、”“。”不占格。
%
%   main 用 SemiBold：影印本里的铅字偏黑，与扫描图对比，SemiBold 的灰度最接近；
%   想要清爽一些可以改成 Medium 或 Regular（正文和西文两处一起改）。
%   heavy 暂时代替原书的粗黑体。
% ------------------------------------------------------------------
\RequirePackage{luatexja-fontspec}
\setmainjfont{ShipporiMinchoB1}[
  Extension = .ttf,
  UprightFont = *-SemiBold,
  BoldFont = *-ExtraBold,
]
\setsansjfont{ShipporiMinchoB1}[
  Extension = .ttf,
  UprightFont = *-ExtraBold,
  BoldFont = *-ExtraBold,
]
\setmainfont{ShipporiMinchoB1}[
  Extension = .ttf,
  UprightFont = *-SemiBold,
  BoldFont = *-ExtraBold,
]
\newjfontfamily\honka@heavy{ShipporiMinchoB1-ExtraBold.ttf}
\newjfontfamily\honka@fam@prefacelarge{HaranoAjiMincho-Medium.otf}[
  TateFeatures = {JFM = honka-reigenv},
]
\newjfontfamily\honka@fam@prefacesmall{ipaexm.ttf}[
  TateFeatures = {JFM = honka-reigenv},
]

\def\honka@font@main{\normalfont}
\def\honka@font@heavy{\honka@heavy}
\def\honka@font@prefacelarge{\honka@fam@prefacelarge}
\def\honka@font@prefacesmall{\honka@fam@prefacesmall}
\def\honka@font@index{\normalfont}

% \honkafont{组名}：切换到这一组的字体（只换字样，不换字号）
\newcommand\honkafont[1]{%
  \@ifundefined{honka@font@#1}%
    {\ClassError{honka}{没有字体组“#1”}{字体组在 honka.cls 的“字体”一节定义。}}%
    {\csname honka@font@#1\endcsname}}

\RequirePackage{luatexja-ruby}

\directlua{require("honka.lua")}

% ------------------------------------------------------------------
% 版框与页面的尺寸（单位 zw，在 \begin{document} 时按基本网格换算）
% ------------------------------------------------------------------
\newdimen\honka@frame@outer   % 外粗线
\newdimen\honka@frame@gap     % 外粗线与内细线的空隙
\newdimen\honka@frame@inner   % 内细线（段间线同粗）
\newdimen\honka@frame@thick   % 框线总厚 = 以上三者之和
\newdimen\honka@pad@h         % 内细线到版心左右的距离
\newdimen\honka@pad@v         % 段的上下边界到文字的距离
\newdimen\honka@tier@ht       % 一段的高（段间线到段间线）
\newdimen\honka@frame@wd      % 框外缘宽
\newdimen\honka@frame@ht      % 框外缘高
\newdimen\honka@frame@x       % 框外缘左上角在纸面上的位置
\newdimen\honka@frame@y
\newdimen\honka@margin@gutter % 订口
\newdimen\honka@margin@top    % 天头（含页码）
\newdimen\honka@nombre@gap    % 页码底边到框顶的距离
\newdimen\honka@nombre@inset  % 页码从框的书口侧边缘往里缩的距离
\newdimen\honka@nombre@size   % 页码字号（各版面统一，不随版面字号变）

\def\honka@setdimens{%
  \honka@frame@outer=0.2\zw
  \honka@frame@gap=0.08\zw
  \honka@frame@inner=0.06\zw
  \honka@frame@thick=\dimexpr\honka@frame@outer+\honka@frame@gap+\honka@frame@inner\relax
  \honka@pad@h=1\zw
  \honka@pad@v=0.6\zw
  % 版框按正文推出：宽 = 一段 25 行 + 左右留白 + 框线，
  % 高 = 三段（每段 20 字 + 上下留白）+ 两道段间线 + 框线
  \honka@tier@ht=\dimexpr\textwidth+2\honka@pad@v\relax
  \honka@frame@wd=\dimexpr\textheight+2\honka@pad@h+2\honka@frame@thick\relax
  \honka@frame@ht=\dimexpr3\honka@tier@ht+2\honka@frame@inner+2\honka@frame@thick\relax
  \honka@margin@top=\dimexpr(\paperheight-\honka@frame@ht)*53/100\relax
  \honka@margin@gutter=\dimexpr(\paperwidth-\honka@frame@wd)*42/100\relax
  \honka@frame@y=\honka@margin@top
  \honka@nombre@gap=0.3\zw
  \honka@nombre@inset=1\zw
  \honka@nombre@size=0.8\zw
}

% 第 #1 段（0, 1, 2）上边界到框外缘顶边的距离
\def\honka@tier@top#1{%
  \dimexpr\honka@frame@thick+#1\honka@tier@ht+#1\honka@frame@inner\relax}

% ------------------------------------------------------------------
% 字号
% ------------------------------------------------------------------
% 按当前字号的倍数设字号，行距同字号
\def\honka@size#1{\fontsize{#1\zw}{#1\zw}\selectfont}
\def\honka@nombrefont{\fontsize{\honka@nombre@size}{\honka@nombre@size}\selectfont}

% ------------------------------------------------------------------
% 网格
%   版面的 setup 用这几条命令设字号、行长、行数。
%   setup 在文档顶层执行，长度一律全局赋值，output routine 里也能用。
% ------------------------------------------------------------------
% 基本网格的原值，\begin{document} 时存下来，正文版面切回来时用
\def\honka@savebase{%
  \xdef\honka@base@topskip{\the\topskip}%
  \xdef\honka@base@parindent{\the\parindent}%
  \xdef\honka@base@maxdepth{\the\maxdepth}%
  \xdef\honka@base@textwidth{\the\textwidth}%
  \xdef\honka@base@textheight{\the\textheight}%
  \xdef\honka@base@framewd{\the\honka@frame@wd}%
  \xdef\honka@base@frameht{\the\honka@frame@ht}}

% 换版框外缘的大小（#1 宽，#2 高），天头、订口按同样的比例重算。
% 版框比正文的大或小的版面（如索引），在 setup 里调用
\def\honka@setframe#1#2{%
  \global\honka@frame@wd=\dimexpr#1\relax
  \global\honka@frame@ht=\dimexpr#2\relax
  \global\honka@margin@top=\dimexpr(\paperheight-\honka@frame@ht)*53/100\relax
  \global\honka@margin@gutter=\dimexpr(\paperwidth-\honka@frame@wd)*42/100\relax
  \global\honka@frame@y=\honka@margin@top}

% 恢复正文的版框。\honkalayout 在执行新版面的 setup 之前调用
\def\honka@baseframe{\honka@setframe{\honka@base@framewd}{\honka@base@frameht}}

% 设版心：#1 = 行长，#2 = 版心的“高”（竖排时是左右方向的宽度）
\def\honka@setgrid#1#2{%
  \global\textwidth=\dimexpr#1\relax
  \global\hsize=\textwidth
  \global\linewidth=\textwidth
  \global\columnwidth=\textwidth
  \global\textheight=\dimexpr#2\relax
  \global\vsize=\textheight}

% n 行所占的版心高（与 jlreq 的算法相同）
\def\honka@lines#1{\topskip+\baselineskip*\numexpr#1-1\relax}

% 设字号和行距，\topskip 和段首缩进随之设为 1 字。
% \maxdepth 照 jlreq 的算法（1.5 字 - \topskip）；不跟着改的话，
% 末行的字身下半超出 \maxdepth，这一行会被挤到下一页
\def\honka@setsize#1#2{%
  \fontsize{#1}{#2}\selectfont
  \global\topskip=1\zw
  \global\maxdepth=\dimexpr1.5\zw-\topskip\relax
  \global\parindent=1\zw}

% 恢复基本网格
\def\honka@basegrid{%
  \normalsize
  \global\topskip=\honka@base@topskip
  \global\maxdepth=\honka@base@maxdepth
  \global\parindent=\honka@base@parindent
  \honka@setgrid{\honka@base@textwidth}{\honka@base@textheight}}

% ------------------------------------------------------------------
% 版面接口
%
%   版面 foo 由 layouts/foo.tex 定义，文件开头写
%     \honka@newlayout{foo}{栏数}{是否编页码 true/false}
%   “栏”是 LaTeX 分页器的一“页”：正文的一段、前言的整个版心都是一栏。
%   凑满“栏数”个栏，就拼成一个物理页输出。
%
%   版面要定义的宏（必需的标 *）：
%     \honka@L@foo@setup *  切到本版面时执行一次：设字号、网格（\honka@setgrid）
%     \honka@L@foo@build *  拼物理页：用 \honka@makepage 把 \honka@col@i、
%                           \honka@col@ii……放进 \honka@pagebox
%     \honka@L@foo@column   每收到一栏时执行，这一栏还在 box 255 里，
%                           栏号是 \honka@ncol（从 1 起）
%     \honka@L@foo@shipped  物理页输出之后执行，用来清理
%     \honka@L@foo@next     output routine 结束前执行，此时 \vsize 已恢复成
%                           \textheight；要让下一栏变短（如索引首页留标题），在这里改
%
%   切换版面时，字体、字号先恢复默认，版框恢复正文的大小，然后才执行 setup。
% ------------------------------------------------------------------
\newcount\honka@maxcols  % 已分配的栏盒子数
\newcount\honka@cols     % 当前版面每个物理页的栏数
\newcount\honka@ncol     % 当前物理页已收的栏数
\newcount\honka@abspage  % 已输出的物理页数（含空白页），决定左右页
\newbox\honka@pagebox
\newif\if@honka@leftpage
\newif\if@honka@numbered

% 第 #1 栏的盒子：\honka@col@i、\honka@col@ii……
\def\honka@col#1{\csname honka@col@\romannumeral#1\endcsname}

\def\honka@newlayout#1#2#3{%
  \expandafter\def\csname honka@L@#1@cols\endcsname{#2}%
  \expandafter\def\csname honka@L@#1@numbered\endcsname{%
    \global\csname @honka@numbered#3\endcsname}%
  \loop\ifnum\honka@maxcols<#2\relax
    \global\advance\honka@maxcols\@ne
    \expandafter\newbox\csname honka@col@\romannumeral\honka@maxcols\endcsname
  \repeat}

% 执行当前版面的宏 #1（setup、build……）；没定义的可选宏是 \relax
\def\honka@L@do#1{\csname honka@L@\honka@layout @#1\endcsname}

% 读入版面：\honkaloadlayouts{cover,preface,body}
\newcommand\honkaloadlayouts[1]{%
  \@for\honka@lname:=#1\do{\expandafter\honka@loadlayout\expandafter{\honka@lname}}}
\def\honka@loadlayout#1{%
  \@ifundefined{honka@L@#1@loaded}{%
    \expandafter\let\csname honka@L@#1@loaded\endcsname\@empty
    \edef\honka@restorecat{\catcode`\noexpand\@=\the\catcode`\@\relax}%
    \makeatletter
    \input{layouts/#1.tex}%
    \honka@restorecat
  }{}}

% 切换版面：\honkalayout[起始页码]{版面名}
%   只能在文档顶层用。先 \clearpage 输出上一版面的最后一页，再切换。
%   编页码的版面：页码奇偶与左右页对不上时，先补一张空白页。
%   空白页和不编页码的版面都不占页码。
\newcommand\honkalayout[2][]{%
  \clearpage
  \@ifundefined{honka@L@#2@build}{%
    \ClassError{honka}{没有版面“#2”}{先用 \string\honkaloadlayouts\space 读入 layouts/#2.tex。}%
  }{%
    \gdef\honka@layout{#2}%
    \global\honka@cols=\csname honka@L@#2@cols\endcsname\relax
    \csname honka@L@#2@numbered\endcsname
    \if\relax\detokenize{#1}\relax\else \setcounter{page}{#1}\fi
    \if@honka@numbered
      \ifodd\numexpr\honka@abspage+\c@page+1\relax \honka@shipblank \fi
    \fi
    \normalfont\normalsize
    \honka@baseframe
    \honka@unanchor
    \honka@L@do{setup}%
  }}

% ------------------------------------------------------------------
% 锚点（跨版面引用）
%   \honkaanchor{键} 之后的字形都带着这个锚点，直到下一个锚点或切换版面。
%   output routine 每收到一栏就扫描一次，键第一次出现的位置写进 .aux：
%     \honka@anchorloc{键}{页码}{栏号}{版面名}
%   下一遍编译读入 .aux 后，任何版面都能用 \honkaref{键} 取页码。
%   页码是那一版面自己的页码，栏号对正文就是段号（1 上、2 中、3 下）。
%   引用在前、锚点在后（如书前的索引引用正文）也没关系，只是要编译两遍，latexmk 会自动重跑。
% ------------------------------------------------------------------
\newattribute\honka@anchorattr
\def\honka@unanchor{\global\honka@anchorattr=-"7FFFFFFF\relax}
\honka@unanchor

\def\honka@anchor#1{%
  \global\honka@anchorattr=\directlua{tex.sprint(honka.new_anchor("\luaescapestring{#1}"))}\relax}
\let\honkaanchor\honka@anchor

% 正文条目的锚点，键是“读音|表记”（表记去掉ルビ和命令）
\def\honka@entryanchor#1#2{%
  \global\honka@anchorattr=\directlua{tex.sprint(honka.new_anchor(honka.entry_key(
    "\luaescapestring{#1}", "\luaescapestring{\detokenize{#2}}")))}\relax}

% 由 Lua 在 output routine 里调用
\def\honka@writeanchor#1#2#3#4{%
  \if@filesw
    \immediate\write\@auxout{\string\honka@anchorloc{\unexpanded{#1}}{#2}{#3}{#4}}%
  \fi}

% .aux 里的记录
\def\honka@anchorloc#1#2#3#4{%
  \expandafter\gdef\csname honka@anc@#1\endcsname{{#2}{#3}{#4}}}

% \honka@getanchor{键}：把位置取到 \honka@ref@page、\honka@ref@col、\honka@ref@layout。
% 还没有记录时页码为 0，并发出 LaTeX 的“引用未定义”警告
\def\honka@getanchor#1{%
  \@ifundefined{honka@anc@#1}{%
    \gdef\honka@ref@page{0}\gdef\honka@ref@col{0}\gdef\honka@ref@layout{}%
    \G@refundefinedtrue
    \@latex@warning{Reference `#1' on page \thepage\space undefined}%
  }{%
    \expandafter\expandafter\expandafter\honka@getanchor@
      \csname honka@anc@#1\endcsname
  }}
\def\honka@getanchor@#1#2#3{%
  \gdef\honka@ref@page{#1}\gdef\honka@ref@col{#2}\gdef\honka@ref@layout{#3}}

% \honkaref{键}：锚点所在页的页码，竖排汉数字（一〇二）；没有记录时排“？”
\newcommand\honkaref[1]{%
  \honka@getanchor{#1}%
  \ifnum\honka@ref@page>\z@ \directlua{honka.kanjinum(\honka@ref@page)}\else ？\fi}

% ------------------------------------------------------------------
% output routine：收一栏；凑满当前版面的栏数，拼成一个物理页输出
% ------------------------------------------------------------------
\def\honka@output{%
  \ifnum\outputpenalty>-\@Mi
    \ifx\honka@layout\@undefined
      \ClassError{honka}{还没选版面}{正文开头先写 \string\honkalayout{...}。}%
      \gdef\honka@layout{}%
    \fi
    \global\advance\honka@ncol\@ne
    % 这一栏里第一次出现的锚点，记下页码（就是正在拼的这一页的页码）和栏号
    \directlua{honka.scan_anchors(255, \the\c@page, \the\honka@ncol, "\honka@layout")}%
    \honka@L@do{column}%
    \global\setbox\honka@col\honka@ncol\box\@cclv
    \ifnum\honka@ncol<\honka@cols\else \honka@shippage \fi
  \else
    % \clearpage 和 \end 塞进来的占位盒（\outputpenalty <= -10001），丢掉。
    % \clearpage 的语义是“换页”，所以不满的当前页也输出。
    % （\newpage 只是“换栏”。）
    \setbox\z@\box\@cclv
    \honka@flush
  \fi
  \deadcycles\z@
  \global\vsize\textheight
  % 第一个 \honkalayout 的 \clearpage 也会进来，那时还没有版面
  \ifx\honka@layout\@undefined\else \honka@L@do{next}\fi
}

% 输出不满的当前页
\def\honka@flush{\ifnum\honka@ncol>\z@ \honka@shippage \fi}

\def\honka@shippage{%
  \global\advance\honka@abspage\@ne
  \begingroup
    % 物理页的序号是奇数时为左页（书口在左），偶数时为右页
    \ifodd\honka@abspage \@honka@leftpagetrue \else \@honka@leftpagefalse \fi
    \if@honka@leftpage
      \honka@frame@x=\dimexpr\paperwidth-\honka@margin@gutter-\honka@frame@wd\relax
    \else
      \honka@frame@x=\honka@margin@gutter
    \fi
    \hoffset=-1in
    \voffset=-1in
    \honka@L@do{build}%
    % 只在 \shipout 这一刻让 \protect 等于 \noexpand（\write 在此时展开）；
    % 不能提前设，否则拼页时 LuaTeX-ja 的 \zw 会失效
    \let\protect\noexpand
    \shipout\box\honka@pagebox
  \endgroup
  \if@honka@numbered \global\advance\c@page\@ne \fi
  \honka@L@do{shipped}%
  \global\honka@ncol\z@
  \@tempcnta\z@
  \loop\ifnum\@tempcnta<\honka@maxcols
    \advance\@tempcnta\@ne
    \global\setbox\honka@col\@tempcnta\box\voidb@x
  \repeat
}

% 空白页（对齐左右页用）
\def\honka@shipblank{%
  \global\advance\honka@abspage\@ne
  \begingroup
    \hoffset=-1in
    \voffset=-1in
    \setbox\z@\vbox to\paperheight{\yoko\vss}%
    \wd\z@=\paperwidth
    \shipout\box\z@
  \endgroup}

% ------------------------------------------------------------------
% 拼页工具（在横排盒子里按纸面坐标放东西，原点为纸面左上角）
% ------------------------------------------------------------------
% 把 #1 拼成一个物理页，放进 \honka@pagebox
\long\def\honka@makepage#1{%
  \global\setbox\honka@pagebox=\vbox to\paperheight{\yoko
    \offinterlineskip
    #1%
    \vss
  }%
  \global\wd\honka@pagebox=\paperwidth}

% 把 #3 的左上角放在纸面坐标 (#1, #2)
\long\def\honka@put#1#2#3{%
  \vbox to\z@{\kern\dimexpr#2\relax\hbox to\z@{\kern\dimexpr#1\relax#3\hss}\vss}}
% 同上，但对齐的是 #3 的右上角
\long\def\honka@putr#1#2#3{%
  \vbox to\z@{\kern\dimexpr#2\relax\hbox to\z@{\kern\dimexpr#1\relax\llap{#3}\hss}\vss}}

% 版框：画在框外缘左上角。
% #1 是段间线到框外缘顶边的距离（sp，逗号分隔），不分段时留空
\def\honka@putframe#1{%
  \honka@put{\honka@frame@x}{\honka@frame@y}{%
    \hbox{\pdfextension literal{\directlua{
      tex.sprint(honka.frame_literal(
        \number\honka@frame@wd, \number\honka@frame@ht,
        \number\honka@frame@outer, \number\honka@frame@gap, \number\honka@frame@inner,
        "#1"))}}}}}

% 单线版框：外缘与标准版框相同，只画一道粗 #1 的线
\def\honka@putsingleframe#1{%
  \honka@put{\honka@frame@x}{\honka@frame@y}{%
    \hbox{\pdfextension literal{\directlua{
      tex.sprint(honka.frame_literal(
        \number\honka@frame@wd, \number\honka@frame@ht,
        \number\dimexpr#1\relax, 0, 0, ""))}}}}}

% 直线：从纸面坐标 (#1, #2) 画到 (#1 + #3, #2 + #4)，粗 #5
\def\honka@putline#1#2#3#4#5{%
  \honka@put{#1}{#2}{%
    \hbox{\pdfextension literal{\directlua{
      tex.sprint(honka.line_literal(
        \number\dimexpr#3\relax, \number\dimexpr#4\relax, \number\dimexpr#5\relax))}}}}}

% 页码：框外上方，靠书口一侧。
% 位置由 \honka@nombre@gap、\honka@nombre@inset 定，版面的 build 里可以临时改
\def\honka@putnombre{%
  \setbox\z@\hbox{\honka@nombrefont （\directlua{honka.nombre(\the\c@page)}）}%
  \if@honka@leftpage
    \honka@put{\honka@frame@x+\honka@nombre@inset}
      {\honka@frame@y-\honka@nombre@gap-\ht\z@-\dp\z@}{\box\z@}%
  \else
    \honka@putr{\honka@frame@x+\honka@frame@wd-\honka@nombre@inset}
      {\honka@frame@y-\honka@nombre@gap-\ht\z@-\dp\z@}{\box\z@}%
  \fi}

% 单栏版面：栏在版框内部居中。
%   \honka@centercol 在 setup 里、设好网格之后调用，算出栏的位置；
%   \honka@putcol 在 build 里放栏盒子。
%   竖排时首行字面离版心右缘 \topskip - 0.5zw，计算时扣掉。
\newdimen\honka@col@dx  % 栏盒右缘到框外缘右边的距离
\newdimen\honka@col@dy  % 栏盒顶边到框外缘顶边的距离
\def\honka@centercol{%
  \global\honka@col@dx=\dimexpr\honka@frame@thick
    +(\honka@frame@wd-2\honka@frame@thick-\textheight)/2
    -(\topskip-0.5\zw)\relax
  \global\honka@col@dy=\dimexpr\honka@frame@thick
    +(\honka@frame@ht-2\honka@frame@thick-\textwidth)/2\relax}
\def\honka@putcol#1{%
  \ifvoid#1\else
    \honka@putr{\honka@frame@x+\honka@frame@wd-\honka@col@dx}
      {\honka@frame@y+\honka@col@dy}{\hbox{\box#1}}%
  \fi}

\AtBeginDocument{%
  \honka@setdimens
  \honka@savebase
  \global\vsize\textheight
  \global\output{\honka@output}%
  \vbadness=\@M
  % PDF 阅读器按右开本显示
  \pdfextension catalog{/PageLayout /TwoPageRight /ViewerPreferences << /Direction /R2L >>}%
}

% ------------------------------------------------------------------
% 通用的正文格式与标记（各版面都能用）
% ------------------------------------------------------------------
\setlength{\parindent}{1\zw}
\clubpenalty=\z@
\widowpenalty=\z@
\interlinepenalty=\z@
\brokenpenalty=\z@

% 傍点：\kenten[点]{文字}，默认芝麻点“﹅”，逐字加一个 ruby
\newcommand\kenten[2][﹅]{%
  \directlua{honka.kenten("\luaescapestring{#2}", "\luaescapestring{#1}")}}

% 均等割り：\kintou[傍点]{宽度}{文字}，把文字均匀摊到给定宽度里。
% 例：\kintou[●]{4\zw}{創始} 排成“創　　始”，每字旁加 ●
\newcommand\kintou[3][]{%
  \hbox to\dimexpr#2\relax{%
    \directlua{honka.spread("\luaescapestring{#3}", "\luaescapestring{#1}")}}}

\endinput
