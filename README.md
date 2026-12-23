# rime-config

这是我的 Rime 配置，中文词库和中英混输词库来自 [雾凇拼音](https://github.com/iDvel/rime-ice/tree/1b6b7d8f02889df9a7fb17e6597bcb4b3835c8f9)。

语法模型使用 [万象 LTS 简体中文](https://github.com/amzxyz/rime-wanxiang-data/releases/download/LTS/wanxiang-lts-zh-hans.gram)，下载 `wanxiang-lts-zh-hans.gram` 到 Rime 用户目录后部署。

## 上下文纠错

手动选择非首选的完整中文候选后，Rime 会记住这次纠正。下次在相同输入方案、前文和编码下输入时，该候选会优先显示。

记录保存在 Rime 用户目录的 `context_memory.tsv`，包含输入方案、前一段中文、当前编码、选中的候选和时间。最多保留 1024 条，30 天后失效，不参与 Git 或 Rime 原生同步。过期记录在下次保存时清理。

- 关闭：从 `luna.schema.yaml` 的 `filters` 中移除 `lua_filter@*context_memory`，重新部署。
- 清空：完全退出鼠须管输入法服务，删除 `context_memory.tsv` 和残留的 `context_memory.tsv.tmp`（如有），再启动。普通用户词库不受影响。

## 中英文排序

同一个编码有中文和英文候选时，手动选择与首选不同语言的完整候选，Rime 会记住这次语言偏好。前文为中文、英文和其他情况分别学习，反向选择会更新偏好。初始偏好来自 `language_seed.tsv`，无需再手动维护。

学习记录保存在 Rime 用户目录的 `language_preferences.tsv`，只包含输入方案、前文语言类别、编码、偏好语言和时间，不额外保存前文或候选词（编码本身可能是英文单词）。最多保留 1024 条，30 天后失效，不参与 Git 或 Rime 原生同步；过期记录在下次保存时清理。

- 关闭：从 `luna.schema.yaml` 的 `filters` 中移除 `lua_filter@*language_preference`，重新部署。
- 清空已学习的偏好：完全退出鼠须管输入法服务，删除 `language_preferences.tsv` 和残留的 `language_preferences.tsv.tmp`（如有），再启动。初始偏好不受影响。
