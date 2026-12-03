% honka.cls —— 《本化聖典大辭林》（大正九年版）复刻排版类
%
% 版面结构（数值来源见 docs/版式.md）：
%   一页 = 一个额缘框，框内上中下三段，段与段之间用细线隔开；
%   每段竖排 25 行，每行 20 字；
%   框外靠书口一侧，每段上方写“柱”（该段出现的条目的假名前三字）；
%   框外上方靠书口一侧写页码，汉数字，从右往左读。
%
% 实现思路：
%   文档整体按 jlreq 竖排（tate），版心 = 一段（\textwidth = 行长，
%   \textheight = 25 行的宽度）。LaTeX 的分页器每填满一“页”，其实就是填满一段。
%   本类替换掉 \output，把每段存进盒子，凑满三段再拼成一个物理页输出。
%   柱由 honka.lua 扫描每段内字形上的条目属性得到。
%
% 引擎：LuaLaTeX（LuaTeX-ja）。
\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{honka}[2026/12/03 v0.1 draft]

\RequirePackage{iftex}
\RequireLuaTeX

% ------------------------------------------------------------------
% 基本版面
%   纸张暂定 JIS B5（182mm × 257mm），接近原书 26～27cm 的开本。
%   和文字号 9.5pt；行距 1.65 字；一段 25 行 × 20 字。
% ------------------------------------------------------------------
\LoadClass[
  tate,
  paper={182mm,257mm},
  fontsize=9.5pt,
  jafontsize=9.5pt,
  line_length=20zw,
  number_of_lines=25,
  baselineskip=1.65zw,
  % 以下两项只为让 jlreq 算出版心，实际页面由本类自己拼（见 \honka@buildpage）
  foot_space=20mm,
  gutter=15mm,
]{jlreq}

% ------------------------------------------------------------------
% 字体：しっぽり明朝 B1（带墨痕的版本，SIL OFL 1.1）
%   正文用 SemiBold：影印本里的铅字偏黑，与扫描图对比，SemiBold 的灰度最接近；
%   想要清爽一些可以改成 Medium 或 Regular（正文和西文两处一起改）。
%   标题、柱暂时用同一家族的 ExtraBold 代替原书的粗黑体。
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

\RequirePackage{luatexja-ruby}

% ------------------------------------------------------------------
% Lua 辅助
% ------------------------------------------------------------------
\newattribute\honka@entryattr
\honka@entryattr=0
\directlua{require("honka.lua")}

% ------------------------------------------------------------------
% 框与页面的尺寸（单位 zw，在 \begin{document} 时按正文字号换算）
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
\newdimen\honka@hashira@gap   % 框外缘到柱的距离
\newdimen\honka@hashira@drop  % 段顶到柱首字的距离
\newdimen\honka@nombre@gap    % 页码底边到框顶的距离
\newdimen\honka@nombre@inset  % 页码从框的书口侧边缘往里缩的距离
\newdimen\honka@ruby@room     % 版心顶边（物理右缘）到首行文字的空当，留给ruby

\def\honka@setdimens{%
  \honka@frame@outer=0.2\zw
  \honka@frame@gap=0.08\zw
  \honka@frame@inner=0.06\zw
  \honka@frame@thick=\dimexpr\honka@frame@outer+\honka@frame@gap+\honka@frame@inner\relax
  \honka@pad@h=1\zw
  \honka@pad@v=0.6\zw
  % jlreq 竖排时 \topskip = 1zw，而字身在基线两侧各占 0.5zw，
  % 所以版心右缘到首行字面之间空出 0.5zw
  \honka@ruby@room=\dimexpr\topskip-0.5\zw\relax
  \honka@tier@ht=\dimexpr\textwidth+2\honka@pad@v\relax
  \honka@frame@wd=\dimexpr\textheight+2\honka@pad@h+2\honka@frame@thick\relax
  \honka@frame@ht=\dimexpr3\honka@tier@ht+2\honka@frame@inner+2\honka@frame@thick\relax
  \honka@margin@top=\dimexpr(\paperheight-\honka@frame@ht)*53/100\relax
  \honka@margin@gutter=\dimexpr(\paperwidth-\honka@frame@wd)*42/100\relax
  \honka@frame@y=\honka@margin@top
  \honka@hashira@gap=0.3\zw
  \honka@hashira@drop=3.3\zw
  \honka@nombre@gap=0.3\zw
  \honka@nombre@inset=1\zw
}

% 第 #1 段（0, 1, 2）上边界到框外缘顶边的距离
\def\honka@tier@top#1{%
  \dimexpr\honka@frame@thick+#1\honka@tier@ht+#1\honka@frame@inner\relax}

% ------------------------------------------------------------------
% 小字号
% ------------------------------------------------------------------
\def\honka@size#1{\fontsize{#1\zw}{#1\zw}\selectfont}
\def\honka@hashirafont{\honka@heavy\honka@size{0.85}}
\def\honka@nombrefont{\honka@size{0.8}}
\def\honka@labelfont{\honka@size{0.65}}
\def\honka@hashirasep{\hspace{1\zw}}

% ------------------------------------------------------------------
% output routine：每次收一段，凑满三段输出一页
% ------------------------------------------------------------------
\newcount\honka@tiers
\newbox\honka@tier@i
\newbox\honka@tier@ii
\newbox\honka@tier@iii
\newbox\honka@pagebox
\newif\if@honka@leftpage

\def\honka@output{%
  \ifnum\outputpenalty>-\@Mi
    \global\advance\honka@tiers\@ne
    \directlua{honka.collect_hashira(255, \the\honka@tiers)}%
    \global\setbox\csname honka@tier@\romannumeral\honka@tiers\endcsname\box\@cclv
    \ifnum\honka@tiers=\thr@@ \honka@shippage \fi
  \else
    % \clearpage 和 \end 塞进来的占位盒（\outputpenalty <= -10001），丢掉。
    % \clearpage 的语义是“换页”，所以把不满三段的当前页也输出。
    % （\newpage 只是“换段”。）
    \setbox\z@\box\@cclv
    \honka@flush
  \fi
  \deadcycles\z@
  \global\vsize\textheight
}

% 输出不满三段的当前页
\def\honka@flush{\ifnum\honka@tiers>\z@ \honka@shippage \fi}

\def\honka@shippage{%
  \begingroup
    \hoffset=-1in
    \voffset=-1in
    \honka@buildpage
    % 只在 \shipout 这一刻让 \protect 等于 \noexpand（\write 在此时展开）；
    % 不能提前设，否则拼页时 LuaTeX-ja 的 \zw 会失效
    \let\protect\noexpand
    \shipout\box\honka@pagebox
  \endgroup
  \global\advance\c@page\@ne
  \global\honka@tiers\z@
  \global\setbox\honka@tier@i\box\voidb@x
  \global\setbox\honka@tier@ii\box\voidb@x
  \global\setbox\honka@tier@iii\box\voidb@x
  \directlua{honka.clear_hashira()}%
}

% 把 #3 的左上角放在纸面坐标 (#1, #2)；坐标原点为纸面左上角
\long\def\honka@put#1#2#3{%
  \vbox to\z@{\kern\dimexpr#2\relax\hbox to\z@{\kern\dimexpr#1\relax#3\hss}\vss}}
% 同上，但对齐的是 #3 的右上角
\long\def\honka@putr#1#2#3{%
  \vbox to\z@{\kern\dimexpr#2\relax\hbox to\z@{\kern\dimexpr#1\relax\llap{#3}\hss}\vss}}

% 拼一个物理页。偶数页在右（书口在右），奇数页在左（书口在左）
\def\honka@buildpage{%
  \ifodd\c@page \@honka@leftpagetrue \else \@honka@leftpagefalse \fi
  \if@honka@leftpage
    \honka@frame@x=\dimexpr\paperwidth-\honka@margin@gutter-\honka@frame@wd\relax
  \else
    \honka@frame@x=\honka@margin@gutter
  \fi
  \global\setbox\honka@pagebox=\vbox to\paperheight{\yoko
    \offinterlineskip
    \honka@putframe
    \honka@puttier{0}\honka@tier@i
    \honka@puttier{1}\honka@tier@ii
    \honka@puttier{2}\honka@tier@iii
    \honka@puthashira{0}{1}%
    \honka@puthashira{1}{2}%
    \honka@puthashira{2}{3}%
    \honka@putnombre
    \vss
  }%
  \global\wd\honka@pagebox=\paperwidth
}

% 框线：画在框外缘左上角
\def\honka@putframe{%
  \honka@put{\honka@frame@x}{\honka@frame@y}{%
    \hbox{\pdfextension literal{\directlua{
      tex.sprint(honka.frame_literal(
        \number\honka@frame@wd, \number\honka@frame@ht,
        \number\honka@frame@outer, \number\honka@frame@gap, \number\honka@frame@inner,
        "\number\dimexpr\honka@tier@top{1}-\honka@frame@inner/2\relax,%
         \number\dimexpr\honka@tier@top{2}-\honka@frame@inner/2\relax"))}}}}}

% 第 #1 段：竖排盒子 #2 的右缘对齐版心右缘（首行在最右）
\def\honka@puttier#1#2{%
  \ifvoid#2\else
    \honka@putr
      {\honka@frame@x+\honka@frame@wd-\honka@frame@thick-\honka@pad@h+\honka@ruby@room}
      {\honka@frame@y+\honka@tier@top{#1}+\honka@pad@v}
      {\hbox{\box#2}}%
  \fi}

% 第 #1 段的柱（Lua 中的段号为 #2）
\def\honka@puthashira#1#2{%
  \setbox\z@\hbox{\tate\honka@hashirafont\directlua{honka.print_hashira(#2)}}%
  \setbox\z@\hbox{\box\z@}%
  \ifdim\wd\z@>\z@
    \if@honka@leftpage
      \honka@putr{\honka@frame@x-\honka@hashira@gap}
        {\honka@frame@y+\honka@tier@top{#1}+\honka@hashira@drop}{\box\z@}%
    \else
      \honka@put{\honka@frame@x+\honka@frame@wd+\honka@hashira@gap}
        {\honka@frame@y+\honka@tier@top{#1}+\honka@hashira@drop}{\box\z@}%
    \fi
  \fi}

% 页码：框外上方，靠书口一侧
\def\honka@putnombre{%
  \setbox\z@\hbox{\honka@nombrefont （\directlua{honka.nombre(\the\c@page)}）}%
  \if@honka@leftpage
    \honka@put{\honka@frame@x+\honka@nombre@inset}
      {\honka@frame@y-\honka@nombre@gap-\ht\z@-\dp\z@}{\box\z@}%
  \else
    \honka@putr{\honka@frame@x+\honka@frame@wd-\honka@nombre@inset}
      {\honka@frame@y-\honka@nombre@gap-\ht\z@-\dp\z@}{\box\z@}%
  \fi}

\AtBeginDocument{%
  \honka@setdimens
  \global\vsize\textheight
  \global\output{\honka@output}%
  \vbadness=\@M
  % PDF 阅读器按右开本显示
  \pdfextension catalog{/PageLayout /TwoPageRight /ViewerPreferences << /Direction /R2L >>}%
}

% ------------------------------------------------------------------
% 正文格式
% ------------------------------------------------------------------
\setlength{\parindent}{1\zw}
\clubpenalty=\z@
\widowpenalty=\z@
\interlinepenalty=\z@
\brokenpenalty=\z@

\endinput
