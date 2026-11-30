# GPG Commit Signing Setup

Current signing key fingerprint (public ID, configured in `gitconfig`):

```text
CE8B89DB892A78F7D406E5BD44932EDB91F5447B
```

> **Security:** Never commit private key exports (`gpg-private.asc`) or passwords to Git.

---

## Using the same GPG key on another system

Works on Linux, WSL, and Windows (with Gpg4win).

1. **Export from an existing machine:**

   ```bash
   gpg --armor --export-secret-keys CE8B89DB892A78F7D406E5BD44932EDB91F5447B > gpg-private.asc
   gpg --export-ownertrust > gpg-ownertrust.txt
   ```

2. **Transfer securely** to the new machine (USB drive, password manager, or `scp`).

3. **Import on the new machine:**

   ```bash
   gpg --import gpg-private.asc
   gpg --import-ownertrust gpg-ownertrust.txt
   ```

4. **Delete `gpg-private.asc` and `gpg-ownertrust.txt`** from both machines once imported.

5. Deploy dotfiles (`dotter deploy`) — Git will sign commits with the same key on both GitHub and Codeberg.

---

## Alternative: Separate GPG key per machine

If you prefer isolated per-device keys:

1. Generate a new key on the new machine:
   ```bash
   gpg --full-generate-key
   ```
2. Export its public key (`gpg --armor --export <KEY_ID>`) and add it to GitHub and Codeberg.
3. Override `user.signingkey` on that machine (e.g. in a machine-local `~/.gitconfig.local`).

---

## Adding the GPG key to Codeberg

1. *(Optional)* Add your Codeberg noreply email as a UID on the key:
   ```bash
   gpg --edit-key CE8B89DB892A78F7D406E5BD44932EDB91F5447B
   # Inside gpg>: adduid -> Name: JellyCat, Email: jellycat@noreply.codeberg.org -> O -> save
   ```
2. Export the public key:
   ```bash
   gpg --armor --export CE8B89DB892A78F7D406E5BD44932EDB91F5447B | wl-copy
   ```
3. Go to **Codeberg → Settings → SSH / GPG Keys → Add GPG Key** and paste the public key block.
4. Sign the 1-minute verification token Codeberg shows:
   ```bash
   echo "<TOKEN>" | gpg -a --default-key 44932EDB91F5447B --detach-sig | wl-copy
   ```
5. Paste the armored signature into **Armored GPG signature** and click **Add key**.

---

## Toggling Verified Identity on Dual-Remote Repos (GitHub vs. Codeberg)

Because `~/.gitconfig` has an `includeIf` rule matching any `codeberg.org` remote URL, adding a `codeberg` remote switches that repo's author to `JellyCat <jellycat@noreply.codeberg.org>` (green **Verified** on Codeberg, unverified on GitHub).

Since neither forge can verify the other's `noreply` address, toggle which forge gets the green **Verified** badge per repo:

- **Green on GitHub** (override locally in `.git/config`):
  ```bash
  git config --local user.name "Imngzx"
  git config --local user.email "117638365+Imngzx@users.noreply.github.com"
  ```

- **Green on Codeberg** (remove local override so `includeIf` applies):
  ```bash
  git config --local --unset user.name
  git config --local --unset user.email
  ```

- **Verify active identity:**
  ```bash
  git config --show-origin --get-regexp '^user\.'
  ```

*(To get green **Verified** on both forges simultaneously, use a single real/alias email verified on both GitHub and Codeberg and added as a UID on the GPG key.)*
