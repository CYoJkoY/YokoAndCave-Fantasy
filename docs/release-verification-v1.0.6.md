# v1.0.6 发布验证记录

本文件把 `v1.0.6` 的四类验证证据固化在仓库内，便于任何人直接复核，无需依赖对话记录。

- 版本：`manifest.json` → `1.0.6`
- 目标分支：`Yoko`
- 标签：`v1.0.6`
- 相关 PR：#19（影子基类 / 孤儿 `.import`）、#20（按钮挂载顺序）、#21（审计文档）

## (a) import 源路径判定（与 release.yml 的 `Validate import source paths` 同一段逻辑）

判定逻辑取自 `.github/workflows/release.yml`：遍历 `MOD_ROOT` 下全部 `*.import`，读取 `source_file="res://..."`，检查 `PROJECT/<source>` 是否存在；不存在则再看同目录下是否有仅大小写不同的同名文件，有则记为 `CASE`，否则记为 `MISSING`；任一类非空即以 exit 1 结束。

修复前（`fc164ce3`）：

```
Import metadata files checked: 837
  MISSING: content/items/bear_sacred_capy/vfx/capy_glow.png.import: res://mods-unpacked/YokoAndCave-Fantasy/content/items/bear_sacred_capy/vfx/capy_glow.png
  MISSING: content/items/bear_sacred_capy/vfx/capy_seal.png.import: res://mods-unpacked/YokoAndCave-Fantasy/content/items/bear_sacred_capy/vfx/capy_seal.png
  MISSING: content/projectiles/player/brave_sword_projectile/brave_sword_projectile.webp.import: res://mods-unpacked/YokoAndCave-Fantasy/content/projectiles/player/brave_sword_projectile/brave_sword_projectile.webp
exit=1
```

修复后：

```
Import metadata files checked: 834
All import metadata source paths match files exactly on the case-sensitive filesystem.
exit=0
```

补充：该判定依赖文件系统的大小写敏感性，而 NTFS 上 `Path.is_file()` 大小写不敏感，本地直接跑会掩盖 `CASE` 类问题。因此另做了一次严格校验（逐级比对目录项的确切文件名，不做大小写折叠）：

```
STRICT (case-sensitive, exact-name) checked: 834
SUMMARY case=0 missing=0
exit=0
```

CI 侧同一判定：任意一次 `v1.0.6` 的 tag push 运行中，`Validate import source paths` 步骤均为 success（见下文 (d)）。

## (b) Godot 3.7-dev1 headless 资源导入 + 脚本解析

### b1. 隔离工程（与 CI 的 `Import resources with Godot` 等价）

新建空工程（仅 `project.godot`），把本仓库复制到 `mods-unpacked/YokoAndCave-Fantasy`，再执行：

```powershell
Godot_v3.7-dev1_win64.exe --path <iso> --editor --headless --quit
```

```
import metadata in isolated project: 834
isolated import exit=0
SCRIPT ERROR count = 0
ERROR lines total  = 0
cyclic mentions    = 0
```

### b2. 实机工程（本模组自声明依赖环境）

在 `Yoko-NewContentLoader` + `Yoko-MoreStatsContainer` + `YokoAndCave-Fantasy` 三者加载的情况下，用临时验证场景读取三条商店脚本：

```
Installing script extension: res://ui/menus/shop/shop.gd      <- Fantasy/extensions/shop.gd
Installing script extension: res://ui/menus/shop/coop_shop.gd <- Fantasy/extensions/coop_shop.gd

shop.gd       can_instance=True  fill_shop_items=YES  set_reroll_button_price=YES  _on_RerollButton_pressed=YES
coop_shop.gd  can_instance=True  fill_shop_items=YES  set_reroll_button_price=YES  _on_RerollButton_pressed=YES
base_shop.gd  can_instance=True  （Fantasy 不再接管该脚本）

SCRIPT ERROR count = 0
cyclic mentions   = 0
```

`--editor --headless --quit` 资源导入：exit 0、`cyclic` 0 次、无解析错误。

### b3. 已知的第三方干扰（范围外）

若同时加载未在本模组 `manifest.json` 中声明的 `_wl-ImprovedTooltips`，该模组会接管 `res://ui/menus/shop/item_popup.gd` 等脚本，使 `ItemPopup` / `ShopItem` 的全局类标识与其自身基类形成回路，进而让任何需要重新编译该继承链的模组报出：

```
Parse Error: The function signature doesn't match the parent. Parent signature is: "ItemPopup _get_item_popup(int)".
Parse Error: The function signature doesn't match the parent. Parent signature is: "void _on_shop_item_focused(ShopItem, int)".
Parse Error: Script isn't fully loaded (cyclic preload?): res://ui/menus/shop/shop.gd
```

A/B 实测：仅移除该模组即全部归零，放回即复现；在改动前的 `fc164ce3` 与本次修复后的任一提交上表现完全一致，说明与本仓库改动无关。

## (c) 残留引用与覆写存在性

```powershell
git grep -n "base_shop" -- '*.gd' '*.tscn' '*.tres' '*.json' '*.yml' '*.cfg'   # 无输出
Test-Path extensions/base_shop.gd                                              # False
Select-String -Path mod_main.gd -Pattern 'base_shop' | Measure-Object          # Count = 0
```

| 文件 | 行 | 覆写 |
| --- | --- | --- |
| `extensions/shop.gd` | 16 / 20 / 24 | `fill_shop_items` / `set_reroll_button_price` / `_on_RerollButton_pressed` |
| `extensions/coop_shop.gd` | 16 / 20 / 24 | `fill_shop_items` / `set_reroll_button_price` / `_on_RerollButton_pressed` |

三个函数体均为「`._` 调用 + 一次服务层分派」，共享实现在 `extensions/services/shop_service.gd`。运行时复核见 b2 的 `VERIFY` 行，两个扩展各返回三个 `YES`。

## (d) 合并与发布

这几项会随每次 `v1.0.6` 重发而变化，因此不写死运行号与提交号，给出可复跑的判定：

```powershell
# 1) 标签与分支 HEAD 一致
git rev-list -n 1 v1.0.6          # 应等于：
git rev-parse Yoko

# 2) 该 tag push 触发的发布运行为 success
gh run list --repo CYoJkoY/YokoAndCave-Fantasy --workflow release.yml --event push --limit 1 \
  --json databaseId,headBranch,conclusion --jq '.[] | "\(.databaseId) \(.headBranch) \(.conclusion)"'

# 3) 运行内关键步骤
gh run view <id> --repo CYoJkoY/YokoAndCave-Fantasy --json jobs \
  --jq '.jobs[].steps[] | .name + " -> " + .conclusion'

# 4) 发布产物
gh release list --repo CYoJkoY/YokoAndCave-Fantasy --limit 1
gh release view v1.0.6 --repo CYoJkoY/YokoAndCave-Fantasy --json assets --jq '.assets[].name'
```

预期结果：

- 标签 `v1.0.6` 与 `Yoko` 分支 HEAD 指向同一提交。
- 该 tag push 的 Build Mod Release 运行 `conclusion = success`，全部步骤 success，其中包含：
  `Validate tag`、`Validate manifest`、`Validate import source paths`、`Import resources with Godot`、
  `Build ModLoader package`、`Verify release package`、`Create GitHub Release`。
- `gh release list` 首行为 `Fantasy-1.0.6.zip  Latest  v1.0.6`，资产为 `Fantasy-1.0.6.zip` 与 `Fantasy-1.0.6.zip.sha256`。

> 说明：每次重指 `v1.0.6` 并重发时，上述产物会重新生成，故本文只固定判定方法与预期结论，不固定一次性运行号。

四类证据之外的审计结论见 `docs/shop-extension-audit.md`。