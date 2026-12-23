#!/usr/bin/env bash
set -euo pipefail
umask 077

case "${1:-}" in
  ""|--ensure|--configure) ;;
  *) echo "Usage: paper-shop-key [--ensure|--configure]" >&2; exit 2 ;;
esac

dir="$HOME/.ssh"
key="$dir/paper_shop_ed25519"
mkdir -p "$dir"
chmod 700 "$dir"
# SSH may connect while the Docker startup hook is still running.
exec 9>"$dir/.paper-shop-key.lock"
flock 9
if [[ ! -e "$key" ]]; then
  if [[ -e "$key.pub" ]]; then
    echo "Private key missing. Revoke the old deploy key before replacing it." >&2
    exit 1
  fi
  ssh-keygen -q -t ed25519 -N '' -C paper-shop-sandbox -f "$key"
fi
chmod 600 "$key"
# Derive the output from the actual identity, never from an arbitrary .pub file.
public=$(ssh-keygen -y -P '' -f "$key")
[[ $public == ssh-ed25519\ * ]] || { echo "Expected an Ed25519 identity" >&2; exit 1; }
if [[ ! -f "$key.pub" ]]; then
  printf '%s\n' "$public" > "$key.pub"
fi

case "${1:-}" in
  --ensure) exit 0 ;;
  --configure)
    # Only change the Paper Shop checkout. Linked worktrees share its config.
    cd "$HOME/workspace/paper-shop"
    case "$(git remote get-url origin)" in
      https://github.com/falconmick/paper-shop.git|git@github.com:falconmick/paper-shop.git) ;;
      *) echo "Unexpected Paper Shop origin. Leaving Git unchanged." >&2; exit 1 ;;
    esac
    git config --local core.sshCommand 'ssh -F /dev/null -o BatchMode=yes -o IdentityAgent=none -o IdentitiesOnly=yes -i ~/.ssh/paper_shop_ed25519 -o StrictHostKeyChecking=yes -o UserKnownHostsFile=/usr/local/etc/paper-shop-github-hosts'
    git remote set-url origin git@github.com:falconmick/paper-shop.git
    ;;
  *)
    printf '%s\n' "$public" '' 'https://github.com/falconmick/paper-shop/settings/keys'
    echo 'Choose Add deploy key. Protect main before enabling Allow write access.'
    ;;
esac
