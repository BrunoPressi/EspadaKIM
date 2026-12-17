# Documentação de Funcionalidades — EspadaKIM

Este documento mantém o histórico e o contexto técnico das funcionalidades do projeto **EspadaKIM** para facilitar a continuidade entre sessões de desenvolvimento.

---

## Visão Geral do Projeto

- **Engine:** Godot 4.8 (GDScript, Forward Plus)
- **Cena Principal:** `res://scenes/world/prototype_stage.tscn`
- **Resolução/Stretch:** `canvas_items` / `expand`
- **Plugin ativo:** `godot_mcp_toolkit` (Autoload: `MCPRuntimeServer`)

### Input Map Configurado (`project.godot`)

| Action | Teclas / Botões |
|---|---|
| `move_left` | `A` |
| `move_right` | `D` |
| `jump` | `W`, `Espaço` |
| `crouch` | `S` |
| `attack` | `Botão Esquerdo do Mouse`, `J` |

---

## Funcionalidades Implementadas

### 1. Fase Protótipo (`PrototypeStage`)
- **Status:** Implementado
- **Arquivos:** `scenes/world/prototype_stage.tscn`
- **Resumo:** Cenário básico de testes com fundo, chão sólido, instância do jogador e câmera fixa.
- **Árvore de nós:**
  ```text
  PrototypeStage (Node2D)
  ├── Background (ColorRect)
  ├── Ground (StaticBody2D)
  │   ├── CollisionShape2D (RectangleShape2D 1600×64)
  │   └── Visual (ColorRect)
  ├── Obstacles (Node2D — instâncias de scenes/world/solid_obstacle.tscn)
  │   ├── LowWall
  │   ├── LowPassageCeiling (vão de 44px para testar agachar)
  │   ├── PlatformHighLeft
  │   ├── PlatformMidRight
  │   ├── PlatformHighRight
  │   ├── WallLeft
  │   └── WallRight
  ├── Destructibles (Node2D — instâncias de scenes/world/destructible_object.tscn)
  │   ├── CrateGround
  │   ├── BarricadeRight
  │   └── CratePlatform
  ├── Player (instância de scenes/player/player.tscn)
  ├── TrainingDummy (instância de scenes/enemies/training_dummy.tscn)
  └── Camera2D (Camera2D)
  ```

---

### 2. Controle do Jogador (`PlayerController`)
- **Status:** Implementado
- **Arquivos:** `scripts/player/player_controller.gd`, `scenes/player/player.tscn`
- **Classe / Tipo:** `PlayerController` (`CharacterBody2D`)
- **Resumo:** Movimentação 2D de plataforma com game feel ajustável pelo Inspetor:
  - **Movimento horizontal:** aceleração e fricção suaves (`move_toward`), além de inversão automática da direção visual (`visual_node.scale.x`) conforme o lado para o qual o jogador anda.
  - **Pulo:** suporte a *coyote time*, *jump buffer* e pulo de altura variável (*jump cut* ao soltar o botão durante a subida).
  - **Agachar:** reduz a velocidade horizontal, encolhe a altura do `RectangleShape2D` (duplicado em runtime para evitar alterar o recurso compartilhado) e do visual mantendo os pés no chão, e verifica teto antes de levantar (`_can_stand_up()` usando `test_move`).
- **Principais `@export`:**
  - *Movimento:* `move_speed` (`260.0`), `acceleration` (`1800.0`), `friction` (`1600.0`), `gravity_scale` (`1.0`)
  - *Pulo:* `jump_force` (`460.0`), `jump_cut_multiplier` (`0.5`), `coyote_time` (`0.1`), `jump_buffer_time` (`0.1`)
  - *Agachar:* `crouch_speed_multiplier` (`0.5`), `crouch_height_scale` (`0.5`)
  - *Referências:* `visual_node` (`Node2D`), `collision_shape` (`CollisionShape2D`)

---

### 3. Ataque de Espada (`SwordAttackComponent`)
- **Status:** Implementado
- **Arquivos:** `scripts/player/sword_attack_component.gd`, `scenes/player/player.tscn`
- **Classe / Tipo:** `SwordAttackComponent` (`Node2D`)
- **Resumo:** Componente responsável pelo ataque básico de espada do jogador.
  - Escuta a ação `attack` em `_physics_process`.
  - Controla duração do golpe (`attack_duration`) e tempo de recarga (`attack_cooldown`).
  - Ativa e desativa o `HitboxComponent` durante a janela ativa do ataque.
  - Anima o golpe visual (`slash_visual`) via `Tween` paralelo (rotação de `swing_start_angle` até `swing_end_angle` com fade-out de opacidade).
  - Como é filho de `Visual` na cena `player.tscn`, acompanha automaticamente a direção (`scale.x`) do jogador.
- **Sinais:**
  - `attack_started`
  - `attack_finished`
- **Principais `@export`:**
  - *Ataque:* `attack_duration` (`0.16`), `attack_cooldown` (`0.25`), `swing_start_angle` (`-70.0`), `swing_end_angle` (`70.0`)
  - *Referências:* `hitbox` (`HitboxComponent`), `slash_visual` (`Node2D`)

---

### 4. Componente de Hitbox (`HitboxComponent`)
- **Status:** Implementado
- **Arquivos:** `scripts/components/hitbox_component.gd`, `scenes/player/player.tscn`
- **Classe / Tipo:** `HitboxComponent` (`Area2D`)
- **Resumo:** Componente reutilizável para detecção de acertos em corpos (`body_entered`) e áreas (`area_entered`).
  - Começa desativado no `_ready()` e é ligado/desligado por `activate()` e `deactivate()`.
  - Evita auto-acerto (`target == owner`) e múltiplos acertos no mesmo alvo durante uma única ativação (`_hit_targets`).
  - Calcula vetor de knockback a partir da posição da hitbox até o alvo e invoca `take_damage(damage, knockback)` se o alvo implementar o método.
- **Sinais:**
  - `hit_landed(target: Node2D)`
- **Principais `@export`:**
  - *Combate:* `damage` (`10`), `knockback_force` (`200.0`)
  - *Referências:* `collision_shape` (`CollisionShape2D`)

---

### 5. Componente de Vida (`HealthComponent`)
- **Status:** Implementado
- **Arquivos:** `scripts/components/health_component.gd`, `scenes/enemies/training_dummy.tscn`
- **Classe / Tipo:** `HealthComponent` (`Node`)
- **Resumo:** Componente reutilizável de gerenciamento de vida com métodos `apply_damage(amount)`, `is_alive()` e `reset_health()`.
- **Sinais:**
  - `health_changed(current_health: int, max_health: int)`
  - `damaged(amount: int)`
  - `died`
- **Principais `@export`:**
  - *Vida:* `max_health` (`50`)

---

### 6. Boneco de Treino (`TrainingDummy`)
- **Status:** Implementado
- **Arquivos:** `scripts/enemies/training_dummy.gd`, `scenes/enemies/training_dummy.tscn`, `scenes/world/prototype_stage.tscn`
- **Classe / Tipo:** `TrainingDummy` (`CharacterBody2D`)
- **Resumo:** Alvo de testes de combate compatível com `HitboxComponent` e `HealthComponent`, instanciado na `PrototypeStage` em `(200, 100)`.
  - Implementa `take_damage(amount, knockback)`, aplicando empuxo horizontal + elevação vertical (`knockback_lift`) com desaceleração por fricção e gravidade.
  - Exibe feedback visual de dano via `Tween` (*hit flash* de cor + efeito *squash & stretch*).
  - Atualiza o `HealthLabel` com a vida atual (`current / max`), exibe `"KO!"` ao morrer, ignora novos golpes durante o respawn (`_is_dead`) e restaura a vida automaticamente após `respawn_delay`.
- **Árvore de nós (`training_dummy.tscn`):**
  ```text
  TrainingDummy (CharacterBody2D) — training_dummy.gd
  ├── CollisionShape2D (RectangleShape2D 32×64)
  ├── HealthComponent (Node) — health_component.gd
  ├── Visual (Node2D)
  │   └── Body (ColorRect)
  └── HealthLabel (Label)
  ```
- **Principais `@export`:**
  - *Física e Knockback:* `gravity_scale` (`1.0`), `knockback_friction` (`1200.0`), `knockback_lift` (`140.0`)
  - *Feedback Visual:* `hit_flash_color`, `hit_flash_duration` (`0.14`), `respawn_delay` (`1.0`)
  - *Referências:* `health_component` (`HealthComponent`), `visual_node` (`Node2D`), `health_label` (`Label`)

---

### 7. Obstáculos Sólidos do Cenário (`SolidObstacle`)
- **Status:** Implementado
- **Arquivos:** `scripts/world/solid_obstacle.gd`, `scenes/world/solid_obstacle.tscn`, `scenes/world/prototype_stage.tscn`
- **Classe / Tipo:** `SolidObstacle` (`StaticBody2D`, com `@tool`)
- **Resumo:** Bloco sólido reutilizável para plataformas, paredes e tetos baixos.
  - Por usar `@tool`, alterar `obstacle_size` ou `obstacle_color` no Inspetor atualiza automaticamente o `RectangleShape2D` (instância independente por nó) e o `ColorRect` visual tanto no editor quanto em execução.
  - Instanciado na `PrototypeStage` sob o nó `Obstacles` com:
    - `LowWall` (bloco de 48×48 para pular por cima),
    - `LowPassageCeiling` (teto com vão de `44px` sobre o chão — bloqueia em pé `64px`, permite passagem agachado `32px` e testa `_can_stand_up()`),
    - `PlatformHighLeft`, `PlatformMidRight` e `PlatformHighRight` (plataformas elevadas calibradas para a altura máxima do pulo `~108px`),
    - `WallLeft` e `WallRight` (paredes laterais sólidas).
- **Árvore de nós (`solid_obstacle.tscn`):**
  ```text
  SolidObstacle (StaticBody2D) — solid_obstacle.gd
  ├── CollisionShape2D (RectangleShape2D)
  └── Visual (ColorRect)
  ```
- **Principais `@export`:**
  - *Dimensões e Visual:* `obstacle_size` (`Vector2(128, 32)`), `obstacle_color`
  - *Referências:* `collision_shape` (`CollisionShape2D`), `visual_rect` (`ColorRect`)

---

### 8. Objetos Destrutíveis (`DestructibleObject`)
- **Status:** Implementado
- **Arquivos:** `scripts/world/destructible_object.gd`, `scenes/world/destructible_object.tscn`, `scenes/world/prototype_stage.tscn`
- **Classe / Tipo:** `DestructibleObject` (`StaticBody2D`, com `@tool`)
- **Resumo:** Caixas e barricadas sólidas destrutíveis com a espada, compostas com `HealthComponent` (padrão `max_health = 30`, ou 3 golpes de espada de dano `10`).
  - Por usar `@tool`, `object_size` e `object_color` atualizam automaticamente o `RectangleShape2D` e o `ColorRect` no editor e em runtime.
  - Implementa `take_damage(amount, knockback)` compatível com `HitboxComponent`, exibindo *hit flash*, tremor na direção do golpe, *squash & stretch* e escurecimento progressivo da cor conforme perde vida (`damaged_color`).
  - Exibe uma barra de vida (`ProgressBar`) sempre visível acima do objeto (reposicionada automaticamente conforme `object_size`), que atualiza a cada golpe e desaparece ao quebrar.
  - Ao chegar a `0` de vida, desativa a colisão imediatamente (`set_deferred`), emite `broken(object_position)`, gera 4 fragmentos animados via `Tween` que se espalham e desaparecem, e remove o nó com `queue_free()`.
  - Instanciado na `PrototypeStage` sob `Destructibles`: `CrateGround` (entre o jogador e o boneco de treino), `BarricadeRight` (barricada sob a `PlatformMidRight`) e `CratePlatform` (caixa sobre a `PlatformMidRight`).
- **Árvore de nós (`destructible_object.tscn`):**
  ```text
  DestructibleObject (StaticBody2D) — destructible_object.gd
  ├── CollisionShape2D (RectangleShape2D 40×40)
  ├── HealthComponent (Node) — health_component.gd (max_health = 30)
  ├── Visual (Node2D)
  │   └── Body (ColorRect)
  └── HealthBar (ProgressBar)
  ```
- **Sinais:**
  - `broken(object_position: Vector2)`
- **Principais `@export`:**
  - *Dimensões e Visual:* `object_size` (`Vector2(40, 40)`), `object_color`, `damaged_color`
  - *Feedback Visual:* `hit_flash_color`, `hit_flash_duration` (`0.12`), `shake_intensity` (`5.0`), `break_duration` (`0.25`)
  - *Barra de Vida:* `health_bar_size` (`Vector2(36, 6)`), `health_bar_offset_y` (`10.0`), `show_health_bar_when_full` (`true`)
  - *Referências:* `health_component` (`HealthComponent`), `collision_shape` (`CollisionShape2D`), `visual_node` (`Node2D`), `visual_rect` (`ColorRect`), `health_bar` (`ProgressBar`)

---

## Modelo para Novas Funcionalidades

Ao criar ou alterar uma funcionalidade, adicione/atualize uma seção seguindo este padrão:

```markdown
### N. Nome da Funcionalidade (`NomeDaClasse`)
- **Status:** Implementado | Em andamento | Script pronto (pendente de cena)
- **Arquivos:** `caminho/do/script.gd`, `caminho/da/cena.tscn`
- **Classe / Tipo:** `NomeDaClasse` (`TipoBase`)
- **Resumo:** Breve descrição do comportamento e regras principais.
- **Sinais:** (se houver)
- **Principais `@export`:** (se houver)
- **Configuração no Editor / Input Map:** (se houver)
```
