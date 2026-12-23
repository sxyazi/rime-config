rm = {
    "piny",  # 拼音
    "pinyin",  # 拼音
    "leix",  # 类型
    "dingy",  # 定义
    "tong",  # 同
    "tongs",  # 同时
    "cain",  # 才能
    "gain",  # 概念
    "chaos",  # 超时
    "shul",  # 数量
    "went",  # 问题
    "conger",  # 从而
    "like",  # 立刻
    "hans",  # 函数
    "shashi",  # 啥事
    "zhengzhou",  # 郑州
    "wangle",  # 忘了
    "banyan",  # 扮演
    "wuxian",  # 无限
    "wuxi",  # 无锡
    "lins",  # 临时
    "yulan",  # 预览
    "jinx",  # 进行
    # 专有名词
    "ip",
    "ios",
    "ui",
}

ins = [
    ("bytes", "bytes", 16400000),
    ("timestamp", "timestamp", 361000000),
]

with open("easy_en.dict.yaml", encoding="utf-8") as f:
    lines = f.readlines()

existing = {parts[1] for line in lines if len(parts := line.strip().split("\t")) >= 2}
ins = sorted((entry for entry in ins if entry[1] not in existing), key=lambda x: x[1])
out = []
for line in lines:
    parts = line.strip().split("\t")
    if len(parts) < 2:
        out.append(line)
        continue
    while ins and ins[0][1] < parts[1]:
        out.append("%s\t%s\t%d\n" % ins.pop(0))
    if parts[1] not in rm:
        out.append("\t".join(parts) + "\n")

if ins and out and not out[-1].endswith("\n"):
    out.append("\n")

out.extend("%s\t%s\t%d\n" % entry for entry in ins)
with open("easy_en.dict.yaml", "w", encoding="utf-8") as f:
    f.writelines(out)
