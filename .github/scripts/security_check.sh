#!/usr/bin/env bash
# Vérifications de sécurité propres à un projet Godot.
# Une ligne légitime peut être autorisée en ajoutant le commentaire
# "# securite-ok: <raison>" à la fin de la ligne.
set -uo pipefail

status=0
fail() { echo "::error::$1"; status=1; }

mapfile -t gd_files < <(git ls-files '*.gd' | grep -v '^addons/')

# 1. APIs qui exécutent du code ou des commandes arbitraires, ou qui
#    désérialisent des objets (vecteurs d'exploit classiques, ex. via
#    une sauvegarde modifiée).
dangerous='OS\.(execute|execute_with_pipe|create_process|create_instance|shell_open|kill)\b|Expression\.new|JavaScriptBridge|bytes_to_var_with_objects|get_var\(\s*true|put_var\([^)]*,\s*true|str_to_var\(|ClassDB\.instantiate\(|\.set_script\(|GDScript\.new\('
if ((${#gd_files[@]})); then
  hits=$(grep -nE "$dangerous" "${gd_files[@]}" | grep -v 'securite-ok' || true)
  if [[ -n "$hits" ]]; then
    echo "$hits"
    fail "API dangereuse utilisée (exécution de code/commande ou désérialisation d'objets). Ajoute '# securite-ok: raison' si c'est voulu."
  fi

  # Chargement de scripts/scènes depuis user:// (fichiers modifiables par le joueur).
  hits=$(grep -nE '(load|ResourceLoader\.load)\(\s*"user://[^"]*\.(gd|tscn|scn|tres|res)"' "${gd_files[@]}" | grep -v 'securite-ok' || true)
  if [[ -n "$hits" ]]; then
    echo "$hits"
    fail "Chargement de ressource depuis user:// : une sauvegarde modifiée pourrait exécuter du code."
  fi
fi

# 2. Fichiers sensibles qui ne doivent jamais être commités.
sensitive=$(git ls-files | grep -E '(^|/)(\.env(\..*)?|export_credentials\.cfg|.*\.(pem|key|keystore|jks|p12|pfx))$' || true)
if [[ -n "$sensitive" ]]; then
  echo "$sensitive"
  fail "Fichier sensible commité (clé, keystore, identifiants d'export)."
fi

if [[ -f export_presets.cfg ]] && grep -nE '(password|keystore/.*_user|api_key)[^=]*="[^"]+"' export_presets.cfg; then
  fail "export_presets.cfg contient un mot de passe ou une clé : utilise des variables d'environnement."
fi

# 3. Fichiers parasites (cache de l'éditeur, sauvegardes temporaires).
junk=$(git ls-files | grep -E '(^|/)\.godot/|\.tmp$|\.import/' || true)
if [[ -n "$junk" ]]; then
  echo "$junk"
  fail "Fichiers temporaires ou cache Godot commités (à supprimer et ignorer)."
fi

# 4. Gros fichiers (> 50 Mo) : bloquent GitHub et alourdissent le dépôt.
while IFS= read -r f; do
  [[ -f "$f" ]] || continue
  size=$(stat -c %s "$f")
  if (( size > 50 * 1024 * 1024 )); then
    fail "Fichier trop gros ($((size / 1024 / 1024)) Mo) : $f — utilise Git LFS."
  fi
done < <(git ls-files)

if ((status == 0)); then
  echo "Aucun problème de sécurité détecté."
fi
exit $status
