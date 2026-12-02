# 扩展脚本审计：重复覆写与影子基类

本文件记录对 `YokoAndCave-Fantasy` 全量 script extension 的审计结论，用于替代「靠人肉记忆判断有没有重复覆写」。
配套改动见 PR #19（影子基类与孤儿 `.import`）与 PR #20（按钮挂载顺序对齐）。

## 扫描方法

1. 解析 `mod_main.gd` 中 `install_script_extensions()` 的清单，得到本模组接管的全部原版脚本路径（下称「扩展目标」）。
2. 对每个扩展目标，沿原版脚本的 `extends` 链上溯，判断链上是否还出现本模组的另一个扩展目标 —— 出现即为**影子基类**（父子脚本被同时接管，同一继承链上有两段被模组改写，ModLoader 的 `take_over_path` 重载顺序会互相打断）。
3. 对比同名前缀的姊妹仓库 `Yoko-YzTato` 的扩展目标，得到跨模组重叠清单（跨模组叠加是 ModLoader 的正常用法，靠 `._` 链式调用组合，不属于本仓库缺陷）。

判定只依赖静态文本（`extends "res://..."` 字面量、`class_name`、`mod_main.gd` 清单），不启动引擎，因此可随时复跑。

## 结论摘要

| 项目 | 结果 |
| --- | --- |
| 本模组扩展目标 | 44 个（unique 44） |
| 同一目标被重复登记 | 0 处 |
| 父子脚本同时接管（影子基类） | 0 处（修复前：shop 家族 1 组） |
| 与 `Yoko-YzTato` 重叠的原版脚本 | 10 个（移除 `extensions/base_shop.gd` 前为 11 个） |

## 1. shop 家族（本次已修）

原版继承关系为 `BaseShop ← Shop`、`BaseShop ← CoopShop`。改动前三者被同时接管，构成影子基类：`base_shop.gd` 扩展覆写 `fill_shop_items`、`set_reroll_button_price`、`_on_RerollButton_pressed`，而 `shop.gd` / `coop_shop.gd` 扩展又建立在被改写的 `BaseShop` 之上，形成循环加载。

| 文件 | 角色 | 处理 |
| --- | --- | --- |
| `extensions/base_shop.gd` | `BaseShop` 的影子基类 | **已删除**，逻辑下沉 |
| `extensions/shop.gd` | `Shop` 扩展 | 三个覆写迁入（:16 / :20 / :24），函数体只做分派 |
| `extensions/coop_shop.gd` | `CoopShop` 扩展 | 三个覆写迁入（:16 / :20 / :24），函数体只做分派 |
| `extensions/services/shop_service.gd` | 共用服务层 | 承接全部共享实现 |

`mod_main.gd` 的扩展清单已不再包含 `"base_shop.gd"`。

## 2. 合法的模组内部继承（不需修改）

`extensions/effects/lightning_chain_on_death/lightning_chain_on_death_effect.gd` 与
`extensions/effects/lightning_chain_on_hit/lightning_chain_on_hit_effect.gd`
都 `extends` 本模组自有的 `extensions/effects/lightning_chain_effect.gd`。

这是模组内部真实的父类复用，父类本身不是原版脚本，不存在「影子基类重载打断」问题，判定为**不需要改**。

## 3. 与 `Yoko-YzTato` 的重叠（不在本仓库范围）

两个模组同时扩展的原版脚本共 **10** 个（在本仓库删除 `extensions/base_shop.gd` 之前为 **11** 个，多出的一个正是 `base_shop.gd`）：

```
enemy.gd                     entity_spawner.gd        main.gd
melee_weapon.gd              player.gd                player_run_data.gd
ranged_weapon.gd             run_data.gd              services/weapon_service.gd
wave_manager.gd
```

处理：**明确不在本次范围**（`Yoko-YzTato` 是独立仓库）。这些是同一原版脚本被两个模组各覆写一次的正常叠加，靠 `._` 链式调用组合；`base_shop.gd` 一项已由本仓库单方面解除，Fantasy 的 `._on_RerollButton_pressed(...)` 仍会先走到 `Yoko-YzTato` 的 `base_shop.gd` 覆写再进入原版，双方 reroll 效果都不丢失。若日后出现某一方覆写丢失，按此清单优先排查。

## 4. 明确的第三方环境问题（不在本次范围）

本机同时安装 `_wl-ImprovedTooltips` 时，该模组接管 `res://ui/menus/shop/item_popup.gd`、`reroll_button.gd`、`item_description.gd`、`stats_container.gd`、`synergy_panel.gd` 等脚本，使 `ItemPopup` / `ShopItem` 的全局类标识失效，任何需要重新编译 shop 继承链的模组都会报：

```
Parse Error: The function signature doesn't match the parent. Parent signature is: "ItemPopup _get_item_popup(int)".
Parse Error: The function signature doesn't match the parent. Parent signature is: "void _on_shop_item_focused(ShopItem, int)".
Parse Error: Script isn't fully loaded (cyclic preload?): res://ui/menus/shop/shop.gd
```

A/B 实测：仅移除该模组，shop 三条路径立即全部安装成功、`SCRIPT ERROR` 归零；放回即复现。在改动前的 `fc164ce3` 与改动后的 `c7143086` 上表现完全相同，说明与本仓库改动无关 —— 判定为**第三方模组与 ModLoader 类型重载的限制**，记录为范围外。

## 复现方式

```powershell
# 残留引用检查（代码与资源文件，应无输出）
git grep -n "base_shop" -- '*.gd' '*.tscn' '*.tres' '*.json' '*.yml' '*.cfg'

# 扩展清单
Select-String -Path mod_main.gd -Pattern '\.gd"' | ForEach-Object { $_.Line.Trim() }

# 覆写存在性
Select-String -Path extensions/shop.gd,extensions/coop_shop.gd -Pattern '^func (fill_shop_items|set_reroll_button_price|_on_RerollButton_pressed)'
```

注：上表的 glob 有意不含 `*.md` —— 本文件自身会以散文形式提到 `base_shop.gd` 这个名字，那是审计说明而非代码引用；除本文件外，仓库内再无任何地方引用该扩展脚本。

影子基类扫描按上文「扫描方法」第 1、2 步即可复算：把清单里的每个 `res://` 路径换成对应原版脚本，读出其 `extends` 目标，检查该目标是否也在清单中。当前结果为空集 —— 即 0 处父子同时接管。