# rime-config

这是我的 Rime 配置，中文词库和中英混输词库来自 [雾凇拼音](https://github.com/iDvel/rime-ice/tree/1b6b7d8f02889df9a7fb17e6597bcb4b3835c8f9)。

语法模型使用 [万象 LTS 简体中文](https://github.com/amzxyz/rime-wanxiang-data/releases/download/LTS/wanxiang-lts-zh-hans.gram)，下载 `wanxiang-lts-zh-hans.gram` 到 Rime 用户目录后部署。

## 上下文调频

使用 [万象拼音](https://github.com/amzxyz/rime-wanxiang/tree/22fe0a7ce1cd2aba7bccb465149eb7d295b36c13) 的上下文调频，根据已上屏的词和最近两词的搭配自动调整当前候选顺序。没有完整前文的学习记录时，会参考最近一词的搭配。

数字后输入量词也会自动排序，如输入 `1` 后输入 `jin`，优先显示「斤」。

学习记录保存在 Rime 用户目录的 `predict.userdb`，支持 Rime 原生同步。

## 成对符号

候选上屏前按 Ctrl + 反斜杠，再输入映射并按空格或回车。常用映射参考[万象成对符号](https://amzxyz.github.io/rime-wanxiang/doc/paired_symbols.html)：

- `md`：`**说明**`
- `it`：`*说明*`
- `k`：《说明》
- `q`：(说明)
- `ln`：`` `说明` ``

完整映射见 `lua/paired_symbols.lua`。按 Esc 或再次按 Ctrl + 反斜杠可取消包裹。
