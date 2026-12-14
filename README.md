# TimeLoopPlatfomer-proto

Prototype Godot (4.6) d'un platformer à boucle temporelle.

## Pull requests et tests automatiques

La branche `main` est protégée : on n'y pousse plus directement, tout passe
par une pull request. Sur chaque PR, la CI (`.github/workflows/ci.yml`) lance :

- **Lint GDScript** : `gdlint` (règles dans `gdlintrc`).
- **Tests Godot** : import headless du projet, chargement de tous les scripts
  et scènes, smoke test de la scène principale, de `world.tscn` et
  `rooms_test.tscn` (180 frames), puis les tests unitaires de `tests/unit/`.
  Toute erreur moteur ou de script fait échouer le job.
- **Sécurité** : recherche de secrets (gitleaks), d'APIs dangereuses
  (`OS.execute`, désérialisation d'objets, chargement de scripts depuis
  `user://`…), de fichiers sensibles ou parasites (`*.tmp`, `.godot/`).

Les PR du propriétaire, de Dependabot et de Claude passent en **auto-merge** :
GitHub les fusionne seul quand tout est vert, et les bloque sinon. Pour garder
une PR ouverte, la passer en brouillon ou lui mettre le label `no-automerge`.

### Lancer les tests en local

```
godot --headless --path . res://tests/test_runner.tscn
```

Pour ajouter un test : créer `tests/unit/test_<sujet>.gd` qui
`extends "res://tests/test_case.gd"` et y écrire des méthodes `test_...`.

### Réglages GitHub nécessaires (une seule fois)

1. *Settings → General → Pull Requests* : cocher **Allow auto-merge** et
   **Automatically delete head branches**.
2. *Settings → Branches → Add classic branch protection rule*, motif `main` :
   **Require a pull request before merging** (sans approbation requise),
   **Require status checks to pass** avec `Lint GDScript`, `Tests Godot` et
   `Sécurité`, et **Do not allow bypassing the above settings**.

Sans la protection de `main`, le workflow d'auto-merge refuse de s'activer.
