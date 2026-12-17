# Regras do Projeto — Godot 4 (GDScript)

## Contexto do Projeto
- **Engine:** Godot 4.3+ (GDScript nativo, sem C#).
- **Estilo:** Plataforma 2D
- **Objetivo atual:** Meu objetivo é criar um jogo Indie estilo Plataforma 2D ao qual eu controlo
um espadachim.

---

## 1. Sintaxe Estrita de Godot 4 (Proibido Godot 3)
Nunca use sintaxe legada da Godot 3. Siga obrigatoriamente os padrões da Godot 4:
- **Anotações:** Use `@export`, `@onready`, `@tool`, `@export_group()` e `@export_range()`. Nunca use `export` ou `onready` sem `@`.
- **Física e Movimento:** Use `CharacterBody2D` / `CharacterBody3D` (nunca `KinematicBody`). Altere a propriedade `velocity` diretamente e chame `move_and_slide()` **sem argumentos**.
- **Sinais (Signals):** Use `meu_sinal.emit(args)` e `meu_sinal.connect(_on_callback)`. Nunca use `emit_signal()` ou `connect("sinal", self, "metodo")`.
- **Assincronismo:** Use `await get_tree().create_timer(1.0).timeout`. Nunca use `yield()`.
- **Instanciação:** Use `cena.instantiate()`. Nunca use `cena.instance()`.
- **Animações por código:** Use `var tween := create_tween()`. Nunca use o nó `Tween`.
- **Mapas 2D:** Prefira `TileMapLayer` em vez do nó legado `TileMap`.
- **Herança:** Use `super()` para chamar métodos da classe pai, nunca `.metodo()`.

---

## 2. Padrões de Código e Tipagem
- **Tipagem estática obrigatória:** Declare tipos em todas as variáveis, parâmetros e retornos de função (ex: `var speed: float = 200.0`, `func apply_damage(amount: int) -> void:`).
- **Exponha variáveis de "Game Feel":** Sempre use `@export` para valores que afetam a sensação do jogo (velocidade, força do pulo, gravidade, cooldown, dano), permitindo ajustes rápidos no Inspetor da Godot sem mexer no código.
- **Convenções de nomenclatura:**
  - Arquivos e pastas: `snake_case` (`player_controller.gd`).
  - Classes (`class_name`): `PascalCase` (`PlayerController`).
  - Variáveis e funções: `snake_case`.
  - Constantes e Enums: `UPPER_SNAKE_CASE`.
  - Nós privados/internos: prefixo `_` (`_is_dashing`).
- **Referências seguras:** Use `@onready var sprite: Sprite2D = $Sprite2D` ou `@export var target: Node2D` em vez de `get_node()` espalhado pelo código. Evite caminhos absolutos (`/root/...`).

---

## 3. Fluxo de Trabalho (Vibe Coding Seguro)
- **Arquivos `.tscn` e `.tres` (perguntar antes):** Sempre que uma funcionalidade exigir criar ou alterar arquivos `.tscn` (ou `.tres`), **pergunte antes** se eu prefiro montar/editar a cena manualmente no editor da Godot (com a lista de nós, propriedades e sinais) ou se você deve gerar/implementar os arquivos `.tscn` automaticamente. Só modifique `.tscn`/`.tres` diretamente após minha confirmação.
- **Escopo fechado:** Altere apenas os arquivos necessários para a tarefa atual. Não refatore nem reescreva mecânicas que já estão funcionando sem permissão.
- **Composição sobre herança:** Prefira componentes pequenos e reutilizáveis (ex: `HealthComponent`, `HitboxComponent`) em vez de scripts gigantes de 500 linhas.
- **Documentação de contexto (`docs/features.md`):** Consulte `docs/features.md` no início de novas sessões para entender o estado atual do projeto e atualize-o sempre que uma nova funcionalidade for criada ou alterada.
- **Pipeline de commit automático por mecânica:** Ao concluir a implementação de uma nova mecânica, execute automaticamente o pipeline local:
  1. Atualize `docs/features.md` com a nova mecânica.
  2. Valide o projeto na Godot em modo `--headless --quit` (via `tools/commit_feature.ps1` ou etapas equivalentes).
  3. Faça um `git commit` local em `main` no padrão Conventional Commits em português (ex.: `feat: <descrição da mecânica>`), **sem executar `git push`**.
  - Pode ser acionado com: `powershell -ExecutionPolicy Bypass -File tools/commit_feature.ps1 -Message "<descrição>"`.
- **Explicação pós-alteração:** Ao terminar uma mudança, informe brevemente:
  1. Quais arquivos foram criados ou alterados.
  2. Se preciso adicionar algum nó, Input Action (em *Project Settings > Input Map*) ou conectar algum sinal no editor da Godot.
  3. Como testar a mudança rapidamente.