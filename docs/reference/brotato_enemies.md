# Brotato の敵一覧

- 出典: [Brotato Wiki](https://brotato.wiki.spellsandguns.com/Enemies)（2026-12-19 に取得）
- ライセンス: [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)。表を抜き出し、Markdown に変換した（画像は除いた）。前書きの決まりは要約して日本語にした
- セルの中の `/` は行の区切り。空欄は Wiki に記載がないもの

## 決まり

- HP・ダメージ・防御力は、最初のウェーブの値に、1ウェーブ進むごとに `+…/wave` を足したもの。速度はウェーブでは変わらない。危険度（Danger）を上げると HP とダメージが増える（Danger 5 で HP は+40%）
- 速度に幅がある敵は、その範囲でランダムに決まる。プレイヤーの基本の速度は 450
- 同時に画面に出る敵は100体まで。超えると、エリートとボス以外のランダムな1体が、素材を落とさずに消える
- First Wave の `D` は危険度。`13 D1:8` は、危険度0ではウェーブ13から、危険度1以上ではウェーブ8から出る
- エリートは危険度2以上のエリートウェーブに出て、ティア4のアイテムが入った箱を落とす。ウェーブ11・12では HP が75%
- エリートとボスは、HP の割合か経過時間のどちらか早いほうで行動（Mutation）が変わる
- ボスはウェーブ20に、2種類のうち1体が出る。危険度5では2体とも、HP 75%（危険度の補正で+40%）で出る


## クラッシュゾーン（基本のマップ）

### 通常の敵（22件）

| Name | Behavior | Health | +hp/wave | Speed | Damage | +dmg/wave | Knockback Resistance | Materials Dropped | Consumable Drop Rate | Loot Crate Drop Rate | First Wave Appearing | ID† |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Tree | Neutral, drops fruit or Crate on death as well as 3 Materials. | 10 | 5 | 0 | 0 | 0 | 1.0 / (can't knockback) | 3 | 100% | 20% | 1 | - |
| Baby Alien | Chases the character, deals damage on touch | 3 | 2.0 | 200-300 | 1 | 0.6 | 0.0 | 1 | 1% | 1% | 1 | 1 |
| Chaser | Chases the character, deals damage on touch, spawns in groups | 1 | 1.0 | 380 | 1 | 0.6 | 0.0 | 1 | 2% | 3% | 2 | 2 |
| Spitter | Runs away from the character if too close, fires projectiles that deal damage on hit | 8 | 1.0 | 200 | 1 | Projectile: 0.75 / Contact: 0.6 | 0.95 | 1 | 3% | 10% | 4 | 3 |
| Charger | Chases the character, can charge with cooldown of 2.5-3.5 seconds, damages on touch | 4 | 2.5 | 400 | 1 | 0.85 | 0.8 | 1 | 1% | 1% | 3 | 4 |
| Pursuer | Chases the character, damages on touch, keeps getting faster each second | 10 | 24.0 | 150, charging up to 600 | 1 | 1.2 | 0.0 | 3 | 3% | 3% | 11 | 5 |
| Bruiser | Chases the character, can charge with cooldown of 2.5-3.5 seconds, damages on touch | 20 | 11.0 | 300 | 2 | 0.85 | 0.9 | 3 | 3% | 3% | 8 | 6 |
| Buffer | Runs away from the character, Buffs other enemies' health by 150%, damage by 25%, and speed by 50%. Buffed enemies are outlined in red | 20 | 3.0 | 150 | 1 | 0.6 | 0.95 | 2 | 1% | 1% | 16 | 7 |
| Fly | Moves around player. / When hit by Ranged Weapons, 50% chance to fire projectiles in random directions. (Melee Weapon hits don't spawn projectiles.) | 15 | 4.0 | 325-375 | 1 | Projectile: 1.0 / Contact: 0.85 | 0.0 | 1 | 1% | 1% | D1 : 4 | 8 |
| Healer | Moves around enemies, healing enemies around it for 100(increasing by 10 each wave) | 10 | 8.0 | 400 | 1 | 0.85 | 0.0 | 2 | 3% | 3% | D1 : 7 | 12 |
| Looter | Runs away from the character, drops a Loot Crate and 8 Materials on death / Has 10% chance to spawn 25 seconds into a wave, and every 15 seconds thereafter. | 5 | 30 | 300-400 | 1 | 0.85 | 0.0 | 8 | 100% | 100% | 3 | 13 |
| Helmet Alien | Chases the character, deals damage on touch | 8 | 4.0 | 225-275 | 1 | 1.0 | 0.5 | 1 | 1% | 1% | 13 / D1: 10 / D4: 4 | 14 |
| Fin Alien | Chases the character, deals damage on touch | 12 | 2.0 | 400 | 1 | 1.0 | 0.0 | 1 | 2% | 3% | 15 / D1 : 9 | 15 |
| Spawner | Spawns 3 Junkie Aliens on death | 10 | 1.0 | 120 | 1 | 0.85 | 0.7 | 1 | 1% | 1% | 14 | 16 |
| Junkie | Moves around player, fires projectiles near player that deals damage | 5 | 5.0 | 350 | 1 | Projectile: 1.0 / Contact: 1.0 | 0.5 | 1 | 1% | 1% | 14 | 17 |
| Horned Bruiser | Chases the character, can charge with cooldown of 2.5-3.5 seconds, damages on touch | 30 | 22.0 | 300 | 1 | 1.15 | 0.9 | 3 | 3% | 3% | 13 / D1 : 8 | 18 |
| Horned Charger | Chases the character, can charge with cooldown of 2.5-3.5 seconds, damages on touch | 12 | 5.0 | 425 | 1 | 1.1 | 0.8 | 1 | 1% | 1% | 18 / D4: 5 | 19 |
| Slasher Egg | Stays still, dies and spawns a Slasher after 5 seconds unless killed | 5 | 3.0 | 0 | 1 | 0.60 | 1.0 / (can't knockback) | 1 | 0% | 0% | D1: 7 | 23 |
| Slasher | Follows the character, runs away if too close, slashes vertically dealing damage from medium range | 50 | 25.0 | 250-300 | 1 | Slash: 1.0 / Contact: 1.15 | 0.9 | 3 | 1% | 1% | D1 : 4 | 24 |
| Tentacle | Follows the character, runs away if too close, attacks in "V" shape from medium range | 100 | 20.0 | 175 | 1 | Slash: 1.0 / Contact: 1.0 | 0.7 | 3 | 2% | 2% | D3 : 13 | 25 |
| Lamprey | Spawns on the wave Bait is bought. Follows the player, charges to the player every 1.5 seconds, shooting projectiles to its left and right during the charge | 30 | 15.0 | 350 | 1 | Projectile: 0.75 / Contact: 0.75 | 0.95 | 1 | 1% | 1% |  | 26 |
| Gobbler | Seeks materials to eat them; eating materials makes it grow. / Has 3% chance to spawn 10 seconds into a wave. / Mutation 0: / Fast but fragile. Killing it makes it drop all the materials it ate. / Mutation 1: / Loses speed but gains max HP. Killing it makes it drop twice the amount of materials it ate. / Mutation 2: / Loses more speed but gains even more max HP. Killing it makes it drop triple the materials eaten. | 5 | 30 | 300-400 | 1 | 0.85 | 0.0 | 8 | 100% | 100% | 1 |  |

### エリート（8件）

| Name | Behavior | Health | +Health per wave | Speed | Damage | +Damage per wave | Coins Dropped | First Wave | ID† |
|---|---|---|---|---|---|---|---|---|---|
| Rhino | Mutation 0: / Charges to the player every 2 seconds, shooting projectiles to its left and right during the charge / Mutation 1(60%HP/25 sec): / Charges to the player every 1.3 seconds for shorter distance, shooting projectiles to its left and right during the charge, at the start of its charge fires extra 2 projectiles | 1 | 750.0 | 250 | 1 | 1.5 | 10 | Elite Waves | 20 |
| Butcher | Mutation 0: / Slashes 4 times every 1.25 seconds around the player pointing to the player. / Mutation 1(70%HP/25 sec): / Slashes 8 times every second in a random pattern around the player in a large area. / Mutation 2(40%HP/40 sec): / Slashes 3 times every 0.75 seconds around the player randomly in a large area that deals 33% less damage. | 1 | 750.0 | 200 | 1 | 1.5 | 10 | Elite Waves | 21 |
| Monk | Mutation 0: / Spawns 15 Slasher Eggs / Mutation 1(10 sec): / Shoots 5 projectiles each second to the player / Mutation 2(30 sec): / Last 10 seconds, runs away from the player, spawning Tentacles / Returns to Mutation 1 | 1 | 700.0 | 350 | 1 | 1.5 | 10 | Elite Waves | 22 |
| Croc | Mutation 0: / Charges to the player every second creating 2 slashes around itself / Mutation 1(60%HP/25 sec): / Charges to the player every second creating a circle of projectiles around the player (making it harder to dodge the charge) | 1 | 750 | 350 | 1 | 1.5 | 10 | Elite Waves | 27 |
| Colossus | Mutation 0: / Chases the player - spawns 50 moving projectiles in a big random area every second / Mutation 1(60%HP/25 sec): / Random walk pattern - spawns circle of projectiles around player that moves every 0.5 seconds | 1 | 750 | 300 | 1 | 1.5 | 10 | Elite Waves | 28 |
| Mantis | Mutation 0: / Chases the player - Slashes 6 times every 1.25 seconds around itself / Mutation 1(60%HP/25 sec): / Chases the player - Charges to player every 1.3 seconds creating slashes around it | 1 | 750 | 250 | 1 | 1.5 | 10 | Elite Waves | 32 |
| Mother | Mutation 0: / Chases the player - Creates a 4-pronged slash moving away from themself every 1.4 seconds / Mutation 1(60%HP/25 sec): / Moves away from the player - Double-slashes every 0.65 seconds in a random pattern around the player; Spawns ~9 Fin Aliens per second (a group of 6 every 0.65 seconds) | 1 | 750 | 250 | 1 | 1.5 | 10 | Elite Waves | 33 |
| Gargoyle | Mutation 0: / Random walk pattern - spawns a big circle of projectiles around itself every 0.3 seconds / Mutation 1(60%HP/30 sec): / Chases the player - spawning 12 projectiles around itself in random pattern every 0.4 seconds / Mutation 2(30%HP/45 sec): / Chases the player - spawns a 3 of projectiles in random directions every 0.01 - 0.15 seconds | 1 | 750 | 350 | 1 | 1.5 | 10 | Elite Waves | 34 |

### ボス（2件）

| Name | Behavior | Health | Speed | Damage | ID† |
|---|---|---|---|---|---|
| Predator | Mutation 0: / Chases the player and dashes. It also surrounds itself in several projectiles that circle the boss. / Mutation 1(50%HP/45 sec): / No longer dashes but starts to emit projectiles in every direction every so often. | 29,250 / D5:30,712 | 300 | Contact: 30 / Projectile: 23 / D5: 41C, 32P | 10 |
| Invoker | Mutation 0: / Every two seconds creates a area of projectiles around the players that spawn after a second of priming. / Mutation 1(75%HP/30 sec): / More projectiles spawn in a much wider area around the player. / Mutation 2(40%HP/60 sec): / Speed increases by 150%, runs all around the area and creates a circle of projectiles around the player. | 29,250 / D5:30,712 | Mutation 0 and 1: 200 / Mutation 2: 500 | Contact: 30 / Projectile: 23 / D5: 41C, 32P | 11 |

## 深淵（DLC: Abyssal Terrors）

### 通常の敵（23件）

| Name | Behavior | Health | +hp/wave | Speed | Damage | +dmg/wave | Armor | +armor / /wave | Knockback Resistance | Materials Dropped | Consumable Drop Rate | Loot Crate Drop Rate | First Wave Appearing | ID† |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Anemone | Wanders slowly and creates a circle of projectiles around that move towards itself. | 8 | 4.0 | 100 | 1 | 0.85 |  |  | 0.6 | 2 | 2% | 2% |  |  |
| Anglerfish | Wanders slowly around until a player comes close, then will chase it charging up to 3 times before briefly stopping and charge again. | 10 | 10 | 200 | 1 | 1.1 |  |  | 0.2 | 3 | 3% | 3% |  |  |
| Blobfish | Slowly wanders around until killed, then spawns 4 Lampreys and a Sea Pig. If the last player weapon hit was done by a melee weapon, it spawns only 2 Lampreys. | 10 | 8.0 | 200 | 1 | 0.6 |  |  | 0.5 | 5 | 5% | 5% |  |  |
| Clam | Runs away if the player is too close, Fires a slow projectile that may directly target the player or somewhere near. | 2 | 3.0 | 130 | 1 | 0.6 |  |  | 0.75 | 2 | 3% | 3% |  |  |
| Colossal Squid | Closes in on the player and fires two crossing spikes toward them. | 30 | 20.0 | 200 | 1 | 1.0 |  |  | 0.75 | 3 | 3% | 3% |  |  |
| Crab | Closes in on the player and then fires a spike and moves backwards. | 4 | 3.0 | 250 | 1 | 0.6 |  |  | 0.5 | 1 | 2% | 2% |  |  |
| Diplocaulus | Slowly wanders the map leaving behind slasher eggs every few seconds. | 30 | 35.0 | 200 | 1 | 0.85 |  |  | 0.8 | 5 | 5% | 5% |  |  |
| Dragonfish | Shoots lines of bullets in the player's direction | 100 | 50 | 300 | 1 | 1.15 |  |  | 0.9 | 8 | 5% | 5% |  |  |
| Goblin Shark | Charges to where the player is moving | 12 | 10.0 | 275 | 1 | 1.1 |  |  | 0.7 | 3 | 1% | 1% |  |  |
| Hermit | Wanders around and heals enemies | 5 | 5.0 | 300 | 1 | 0.85 | 1 | 0.25 | 0.5 | 2 | 3% | 3% |  |  |
| Iron Lung | Iron Lung is spawned by Stargazers, who will seek it out and enter it. After a few seconds of mutation (during which it bobs and turns red), a Dragonfish spawns. | 5 | 4.0 | 0 | 1 | 0.25 | 3 | 0.5 | 1.0 / (can't knockback) | 1 | 0% | 0% |  |  |
| Lobster | Chases the player and takes reduced damage from all sources. | 1 | 5.0 | 250 | 1 | 0.85 | 1 | 0.5 | 0.25 | 1 | 1% | 1% |  |  |
| Looting Pig | Runs around, drops a crate on death | 5 | 30.0 | 350 | 1 | 0.85 |  |  | 0.0 | 8 | 100% | 100% |  |  |
| Narwhal | Closes in on the player and can charge toward them, firing a spike in front of it. | 10 | 8.0 | 250 | 1 | 1.15 |  |  | 0.9 | 2 | 3% | 3% |  |  |
| Plankton | Chases the player and sometimes charges a small distance . | 1 | 1.0 | 225 | 1 | 0.4 |  |  | 0.0 | 1 | 1% | 1% |  |  |
| Pufferfish | Explodes into 10 projectiles when killed by non melee damage or when it dies after being charmed. | 5 | 2.0 | 175 | 1 | 0.85 |  |  | 0.7 | 2 | 3% | 1% |  |  |
| Sea Pig | Wanders around, drops a fair number of materials and gives 1 curse on death | 30 | 15.0 | 150 | 1 | 0.85 |  |  | 0.6 | 5 | 1% | 1% |  |  |
| Shrimp | Chases the character, deals damage on touch | 2 | 2.0 | 300 | 1 | 0.6 |  |  | 0.0 | 1 | 1% | 1% |  |  |
| Stargazer | Moves toward its Iron Lung, becomes buffed if its iron lung dies | 30 | 15.0 | 100 | 1 | 0.85 |  |  | 0.5 | 3 | 2% | 2% |  |  |
| Stonefish | Slowly wanders the map buffing enemies and spawning six projectiles around the player every few seconds. / Buffed enemies gain +150% health, +25% damage, and +50% speed, and are outlined in red. | 20 | 5.0 | 150 | 1 | 0.6 |  |  | 0.7 | 2 | 3% | 3% |  |  |
| Vampire Squid | Chases the player while firing two projectiles in front of itself. | 10 | 5.0 | 275 | 1 | 1.0 |  |  | 0.0 | 1 | 1% | 1% |  |  |
| Viperfish | Starts growing after spawning, after a few seconds starts chasing the player. | 1 | 3.0 | 80 | 1 | 0.65 |  |  | 0.0 | 1 | 2% | 2% |  |  |
| Walrus | Charges towards the player every few seconds. | 40 | 25.0 | 200 | 1 | 1.2 |  |  | 0.9 | 3 | 3% | 3% |  |  |

### エリート（9件）

| Name | Behavior | Health | +Health per wave | Speed | Damage | +Damage per wave | Armor | +Armor per wave | Coins Dropped | First Wave | ID† |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Bat | Mutation 0: / Closes in on the player and spawns a circle of projectiles around them. These projectiles move toward the player at varying speeds before disappearing. / Mutation 1(60%HP/25 sec): / Closes in on the player and fires a twisting circle of projectiles from itself toward the player. | 1 | 750.0 | 300 | 1 | 1.5 |  |  | 10 | Elite Waves |  |
| Giant | Mutation 0: / Chases the player, with 2 lines of projectiles slowly extending and orbiting around it. / Mutation 1(70%HP/25 sec): / Chases the player, still with 2 lines of projectiles orbiting around it, and fires 2 parallel spikes toward the player. / Mutation 2(40%HP/55 sec): / Chases the player, charging toward them regularly. | 1 | 750.0 | 250 | 1 | 1.5 |  |  | 10 | Elite Waves |  |
| Giant Isopod | Mutation 0: / Chases the player and fires numerous projectiles forming a spiral around itself. / Mutation 1(60%HP/25 sec): / Chases the player and fires a burst of projectiles toward them. | 1 | 750.0 | 200 | 1 | 1.5 |  |  | 10 | Elite Waves |  |
| Impaled Worm | Mutation 0: / Moves randomly and charges to a random position near the player, firing 3 consecutive spikes toward them. / Mutation 1(60%HP/25 sec): / Chases the player and regularly charges toward them while firing numerous spikes in all directions from itself. | 1 | 750.0 | 250 | 1 | 1.5 |  |  | 10 | Elite Waves |  |
| Jellyfish | Mutation 0: / Chases the player while having 4 projectiles orbiting around itself and regularly spawning a large circle of projectiles moving inward. / Mutation 1(60%HP/25 sec): / Remains stationary while still having 4 orbiting projectiles and spawning a larger circle of projectiles around itself. Also fires lines of projectiles toward the player. | 1 | 750.0 | 225 | 1 | 1.5 |  |  | 10 | Elite Waves |  |
| Megalodon | Mutation 0: / Chases the player and regularly charges toward them while firing bursts of projectiles. / Mutation 1(60%HP/25 sec): / Chases the player and charges toward them more frequently while firing circles of projectiles from itself. | 1 | 750.0 | 350 | 1 | 1.5 |  |  | 10 | Elite Waves |  |
| Prisoner | Mutation 0: / Chases the player and spawns a small circle of 6 projectiles that move inward indefinitely. / Mutation 1(75%HP/20 sec): / Closes in on the player, spawning 2 consecutive circles of projectiles around them. / Mutation 2(40%HP/40 sec): / Chases the player while continuing to spawn 2 consecutive circles of projectiles around them. | 1 | 750.0 | 200 | 1 | 1.5 |  |  | 10 | Elite Waves |  |
| Spider Crab | Mutation 0: / Moves randomly and spawns numerous crabs. / Mutation 1(85%HP/12 sec): / Closes in on the player and fires spikes toward them. / Mutation 2(50%HP/35 sec): / Closes in on the player and fires 4 spikes toward them in 4 directions. | 1 | 750.0 | 200 | 1 | 1.5 |  |  | 10 | Elite Waves |  |
| Turtle | Mutation 0: / Chases the player while firing 8 spikes around them, heading inward. / Mutation 1(60%HP/25 sec): / Closes in on the player, regularly firing 3 spikes toward them in a random pattern. | 1 | 700 | 200 | 1 | 1.5 | 3 | 0.5 | 10 | Elite Waves |  |

### ボス（2件）

| Name | Behavior | Health | Speed | Damage | ID† |
|---|---|---|---|---|---|
| Dead Whale | Mutation 0: / Moves randomly and fires 3 waves of 6 projectiles toward the player at regular intervals. / Mutation 1(70%HP/20 sec): / Chases the player, regularly charging toward them while firing numerous projectiles at varying speeds in all directions. / Mutation 2(40%HP/45 sec): / Chases the player more frequently, charging more often while spawning a large circle of projectiles around itself. | 31,625 / D5:33,206 | 200 | Contact: 30 / Projectile: 23 / D5: 41C, 32P |  |
| Eel | Mutation 0: / Chases the player, firing a stream of projectiles. / Mutation 1(70%HP/25 sec): / Moves randomly and spawns a spiral of projectiles centered on the player, which then move toward them. / Mutation 2(40%HP/55 sec): / Chases the player while continuing to spawn spirals of projectiles and having four lines of projectiles orbiting around it. | 31,625 / D5:33,206 | 150 | Contact: 30 / Projectile: 23 / D5: 41C, 32P |  |

## ジャングル（DLC: Primal Dread）

### 通常の敵（31件）

| Name | Behavior | Health | +hp/wave | Speed | Damage | +dmg/wave | Armor | +armor / /wave | Knockback Resistance | Materials Dropped | Consumable Drop Rate | Loot Crate Drop Rate | First Wave Appearing | ID† |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Alamosaurus | Spawn a baby dino egg | 20 | 25.0 | 200 | 1 | 0.85 | 0 | 0.0 | 1.0 | 5 | 5% | 5% | 6 |  |
| Ankylosaurus | Follows the player and charge when players get close | 25 | 12.0 | 250-300 | 1 | 1.1 | 0 | 0.0 | 0.7 | 3 | 1% | 1% | 8 |  |
| Baby Pterosaur | Follows the player and inflicts damage on contact | 4 | 1.0 | 175-275 | 1 | 0.85 | 0 | 0.0 | 0.0 | 1 | 1% | 1% | 2 |  |
| Baby T-Rex | Spawn from a baby dino egg, follows the player faster and faster | 8 | 5.0 | 200-300 | 1 | 0.6 | 0 | 0.0 | 0.0 | 1 | 1% | 1% | 6 |  |
| Baby Triceratops | Follows the player and inflicts damage on contact | 2 | 2.0 | 175-225 | 1 | 0.6 | 0 | 0.0 | 0.0 | 1 | 1% | 1% | 1 |  |
| Carnivorous plant | Shoots bullets in a cross pattern | 7 | 5.0 | 0 | 1 | 1.0 | 0 | 0.25 | 1.0 | 3 | 0% | 0% | 4 |  |
| Mother Carnivorous plant | Shoots bullets in loop in a circle pattern | 35 | 16.0 | 0 | 1 | 1.15 | 0 | 0.5 | 1.0 | 7 | 0% | 0% | 7 |  |
| Dilophosaurus | Spit bullets in front of itself | 5 | 7.0 | 250 | 1 | 1.1 | 0 | 0.0 | 0.2 | 3 | 3% | 3% | 3 |  |
| Dimetrodon | Jumps to the player and throw 8 bullets on stomp, explodes into 8 projectiles when killed by non melee damage or when it dies after being charmed. | 5 | 2.0 | 175 | 1 | 0.85 | 0 | 0.0 | 0.7 | 2 | 3% | 1% | 8 |  |
| Dino Egg | Spawn a baby T-Rex | 6 | 4.0 | 0 | 1 | 0.25 | 0 | 0.0 | 1.0 | 1 | 0% | 0% | 6 |  |
| Enigmacursor | Spit bullets within short range | 3 | 4.0 | 130 | 1 | 0.75 | 0 | 0.0 | 0.25 | 1 | 1% | 1% | 2 |  |
| Gallimimus | Follows the player and charges it if too close | 4 | 2.5 | 200-300 | 1 | 0.6 | 0 | 0.0 | 0.0 | 1 | 1% | 1% | 3 |  |
| Giant Dragonfly | Wanders around and charge the player if too close | 4 | 2.0 | 100-300 | 1 | 0.85 | 0 | 0.0 | 0.0 | 1 | 1% | 1% | 4 |  |
| Graciliceratops | Follows the player and inflicts damage on contact | 2 | 2.0 | 225-375 | 1 | 0.6 | 0 | 0.0 | 0.0 | 1 | 1% | 1% | 5 |  |
| Hesperosaurus | Shoots 3 short bullets in a fan pattern | 25 | 12.0 | 250-300 | 1 | 1.1 | 0 | 0.0 | 0.7 | 2 | 1% | 1% | 8 |  |
| Iguanodon | Spawns in group on the side of the area and charges through the map | 16 | 8.0 | 750-850 | 1 | 1.0 | 0 | 0.0 | 0.35 | 2 | 1% | 1% | 15 |  |
| Jeholopterus | Wanders around and follows the player if too close | 3 | 2.0 | 130-170 | 1 | 0.85 | 0 | 0.0 | 0.0 | 1 | 1% | 1% |  |  |
| Lystrosaurus | Follows the player and inflicts damage on contact | 3 | 3.0 | 150-200 | 1 | 0.6 | 0 | 0.0 | 0.0 | 1 | 1% | 1% | 6 |  |
| Oviraptor | Spawns in group on the side of the area and charges through the map | 4 | 5.0 | 475-825 | 1 | 0.6 | 0 | 0.0 | 0.25 | 1 | 1% | 1% | 2 |  |
| Pachycephalosaurus | Charges the player and deflects bullets while charging | 12 | 10.0 | 250-300 | 1 | 1.0 | 0 | 0.0 | 0.7 | 4 | 1% | 1% | 5 |  |
| Pachyrhinosaurus | Chases the player in pack and spawn 2 slashes in front of them | 15 | 10.0 | 250-300 | 1 | 1.1 | 0 | 0.0 | 0.7 | 4 | 1% | 1% | 6 |  |
| Parasaurolophus | Chases the player vertically and charges horizontally in a long range | 16 | 8.0 | 250-300 | 1 | 1.1 | 0 | 0.0 | 0.5 | 2 | 1% | 1% | 7 |  |
| Pterosaur | Spawns in numbers and charge the player in short range | 8 | 6.0 | 250-350 | 1 | 0.85 | 0 | 0.0 | 0.0 | 2 | 1% | 1% | 4 |  |
| Pyroraptor | Fast dino that chases the player | 4 | 5.0 | 250-450 | 1 | 0.6 | 0 | 0.0 | 0.0 | 2 | 1% | 1% | 4 |  |
| Stegosaurus | Shoots 5 short bullets in a fan pattern | 50 | 20.0 | 250-300 | 1 | 1.1 | 0 | 0.0 | 0.7 | 4 | 1% | 1% | 12 |  |
| Tsintaosaurus | Moves around enemies, healing enemies around it for 100 (increasing by 10 each wave). | 20 | 15.0 | 400 | 1 | 0.85 | 0 | 0.0 | 0.0 | 2 | 3% | 3% | 5 |  |
| Triceratops | Chases the player vertically and charges horizontally in a long range | 70 | 30.0 | 250-300 | 1 | 1.1 | 0 | 0.0 | 0.7 | 3 | 1% | 1% | 13 |  |
| Velociraptor | Spawn on the edge of the map and chase the player in target's range | 6 | 8.0 | 225-275 | 1 | 0.6 | 0 | 0.0 | 0.0 | 2 | 1% | 1% | 3 |  |
| Velociraptor++ (Clever Girl) | Spawn on the edge of the map and chase the player in target's range, plus a charging attack with a warning line. Tougher variant whose id is listed in the Clever Girl challenge's species list, together with Velociraptor, Pyroraptor and Oviraptor; kills of any of them count toward the goal. | 15 | 12.0 | 225-275 | 1 | 0.6 | 0 | 0.0 | 0.0 | 2 | 1% | 1% | Not in spawn tables |  |
| Gobbler (Jungle) | Seeks materials to eat them; eating materials makes it grow. / Has 3% chance to spawn 10 seconds into a wave. / Mutation 0: / Fast but fragile. Killing it makes it drop all the materials it ate. / Mutation 1: / Loses speed but gains max HP. Killing it makes it drop twice the amount of materials it ate. / Mutation 2: / Loses more speed but gains even more max HP. Killing it makes it drop triple the materials eaten. | 5 | 30.0 | 300-400 | 1 | 0.85 | 0 | 0.0 | 0.5 | 8 | 100% | 100% | 1 |  |
| Harpymimus | Runs away from the character, drops a Loot Crate and 8 Materials on death / Has 10% chance to spawn 25 seconds into a wave, and every 15 seconds thereafter. | 5 | 30.0 | 300-400 | 1 | 0.85 | 0 | 0.0 | 0.0 | 8 | 100% | 100% | 1 |  |

### エリート（7件）

| Name | Behavior | Health | +Health per wave | Speed | Damage | +Damage per wave | Armor | +Armor per wave | Coins Dropped | First Wave | ID† |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Baryonyx | Mutation 0: / Shoots three lasers in cross pattern around itself. / Mutation 1(50%HP/30 sec): / Shoots 2 parallel lasers to the player. | 1 | 750.0 | 250-300 | 1 | 1.1 | 0 | 0.0 | 20 | Elite Waves |  |
| Carnotaurus | Mutation 0: / Jump in the air and stomp at the player position while spawning a circle of bullets. / Mutation 1(50%HP/40 sec): / Shoots laser that follows the player. | 1 | 750.0 | 250 | 1 | 1.5 | 0 | 0.0 | 10 | Elite Waves |  |
| Diplodocus | Mutation 0: / Spawns alamosaurus around itself. / Mutation 1(50%HP/25 sec): / Shoots 8 slashes in front of itself in the direction of the player. | 1 | 750.0 | 250 | 1 | 1.5 | 0 | 0.0 | 10 | Elite Waves |  |
| Quetzalcoatlus | Mutation 0: / Shoots acid bullets to the direction of the player. / Mutation 1(40%HP/30 sec): / Charges the player while shooting acid slashes to its sides. | 1 | 750.0 | 250 | 1 | 1.5 | 0 | 0.0 | 10 | Elite Waves |  |
| Silesaurus | Mutation 0: / Spawns enigmacursor around itself. / Mutation 1(85%HP/10 sec): / Shoots group of bullets to the player. / Mutation 2(50%HP/35 sec): / Shoots even larger group of bullets. | 1 | 750.0 | 200 | 1 | 1.5 | 0 | 0.0 | 10 | Elite Waves |  |
| Spinosaurus | Mutation 0: / Dash to the player and generate slashes. / Mutation 1(30%HP): / Creates spiral of bullets around itself. | 1 | 750.0 | 250 | 1 | 1.5 | 0 | 0.0 | 10 | Elite Waves |  |
| Therizinosaurus | Mutation 0: / Spawns slashes in the direction of the player. / Mutation 1(45%HP/30 sec): / Spawns rotating circles of projectiles. | 1 | 550.0 | 250 | 1 | 1.5 | 0 | 0.0 | 10 | Elite Waves |  |

### ボス（2件）

| Name | Behavior | Health | Speed | Damage | ID† |
|---|---|---|---|---|---|
| Brachiosaurus | Mutation 0: / Stomps its foot at the player position (the foot follows the player and stomps on it, shooting bullets in a circle as it lands). / Mutation 1(70%HP/15 sec): / Spawns its head on the side of the map and shoots lasers. / Mutation 2(30%HP/75 sec): / Returns to shooting lasers while stomping with its foot. | 15,000 / D5: 21,000 | 250-300 | Contact: 30 / Projectile: 23 / D5: 41C, 32P |  |
| Tyrannosaurus | Mutation 0: / Shoots a laser at player and shoots slashes in a jaw shape in close range. / Mutation 1(70%HP/15 sec): / Shoots a laser that follows the player, while still attacking the player in close range. | 15,000 / D5: 21,000 | 200 | Contact: 30 / Projectile: 23 / D5: 41C, 32P |  |

## ウェーブの長さ

| Wave | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Duration (sec) | 20 | 25 | 30 | 35 | 40 | 45 | 50 | 55 | 60 | 60 | 60 | 60 | 60 | 60 | 60 | 60 | 60 | 60 | 60 | 90 |

## 使われていない敵

| Name | Behavior | Health | +hp/wave | Speed | Damage | +dmg/wave | Materials Dropped | Consumable Drop Rate | Loot Crate Drop Rate | First Wave Appearing | ID† |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Corrupted Tree | No longer spawns in the game, but exists in game files. / Stands in place, creates circling projectiles that deal damage | 15 | 13.0 | 0 | 1 | 1.1 | 0 | 0% | 0% | D1 : 15 | 9 |
