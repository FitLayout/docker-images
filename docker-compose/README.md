FitLayout/2 - Docker Compose
============================

(c) 2015-2026 Radek Burget (burgetr@fit.vutbr.cz)

This docker compose bundle runs a complete FitLayout web application:

| Service | Image | Purpose | Host port |
|---|---|---|---|
| `front-server` | nginx:stable-alpine | HTTPS front server (Let's Encrypt certificates), routes the paths below | 80, 443 |
| `certbot` | certbot/certbot | Renews the certificates | – |
| `backend-server` | fitlayout/fitlayout-server | FitLayout REST API (`/api`) | 8400 |
| `page-view` | fitlayout/fitlayout-frontend | PageView browser application (`/browser`) | 8440 |
| `keycloak` | quay.io/keycloak/keycloak | Identity provider: registration, login, password reset, user administration (`/idp`) | 127.0.0.1:8420 |
| `keycloak-db` | postgres:17-alpine | Keycloak database | – |

The images `fitlayout-server` and `fitlayout-frontend` depend on `fitlayout/fitlayout-core`.

Persistent data is stored in docker volumes:

* `fitlayout-storage` – FitLayout repositories
* `fitlayout-keycloakdb` – Keycloak database (user accounts, sessions, realm configuration)

## How the authentication works

Users register and sign in in Keycloak (realm `fitlayout`). PageView obtains an access
token from Keycloak (OpenID Connect, authorization code flow with PKCE) and sends it with
every API request. The FitLayout server verifies the token signature using the Keycloak
signing keys (fetched from the internal URL `http://keycloak:8080/idp/realms/fitlayout/...`)
and checks the token issuer (the public Keycloak URL) and audience (`fitlayout-api`).

Users that are not signed in work as the anonymous `guest` user. The realm roles are:

* `user` – assigned automatically to every registered user,
* `admin` – FitLayout administrator; can see all repositories in PageView
  (*Administration*), manage users and see login events in the Keycloak console
  (*Administration → Users*).

Keycloak stores user names in lowercase. FitLayout assigns repositories to their owners
by the user name.

## Configuration files

| File | Contents |
|---|---|
| `FrontServer/default.conf` | nginx configuration: host name, certificate paths, routing |
| `init-letsencrypt.sh` | host name and e-mail for the Let's Encrypt certificate |
| `keycloak/fitlayout-realm.json` | definition of the `fitlayout` realm, imported on the **first** Keycloak start only |
| `/opt/config/keycloak/keycloak.env` | Keycloak public URL, database and temporary admin passwords, SMTP settings for the realm import |
| `/opt/config/fitlayout-server/config.properties` | FitLayout server settings: JWT issuer, mail, public URLs (overrides the defaults of the image) |
| `/opt/config/fitlayout-server/browser-extensions/` | browser extensions installed in the rendering backend |

The host name `layout.fit.vutbr.cz` appears in the following settings. For a different
host, change all of them consistently:

* `FrontServer/default.conf` – `server_name` (twice) and the `ssl_certificate*` paths,
* `init-letsencrypt.sh` – `domains` (and `email`),
* `keycloak.env` – `KC_HOSTNAME=https://<host>/idp` and `FITLAYOUT_PUBLIC_URL=https://<host>`,
* `config.properties` of the server – `mp.jwt.verify.issuer=https://<host>/idp/realms/fitlayout`
  (must be exactly `KC_HOSTNAME` + `/realms/fitlayout`, otherwise all sign-ins are rejected)
  and `fitlayout.repository.url`.

## Fresh installation

### Prerequisites

* A host with Docker and the Docker Compose plugin (`docker compose`).
* A public DNS name of the host and open ports 80 and 443.
* An SMTP server for password reset e-mails and FitLayout notifications.

### 1. Get the sources

```bash
git clone https://github.com/FitLayout/docker-images.git
cd docker-images
git submodule update --init --recursive
cd docker-compose
```

### 2. Create the configuration

```bash
sudo ./init-config-files.sh
```

The script creates the files in `/opt/config`. Run it only once: running it again
overwrites the server configuration. It generates random passwords for the Keycloak
database and for the temporary Keycloak administrator and prints the admin password.

Then review and edit:

* `/opt/config/keycloak/keycloak.env` – `KC_HOSTNAME`, `FITLAYOUT_PUBLIC_URL` and the
  `FITLAYOUT_SMTP_*` / `FITLAYOUT_MAIL_SENDER` settings. Keycloak reads the SMTP settings
  only when it creates the realm on the first start; to change them later, use the Keycloak
  console (*Realm settings → Email*).
* `/opt/config/fitlayout-server/config.properties` – `mp.jwt.verify.issuer`, the
  `fitlayout.smtp.*` settings, `fitlayout.mail.sender` and `fitlayout.repository.url`.
* `FrontServer/default.conf` and `init-letsencrypt.sh` when using a different host name
  (see [Configuration files](#configuration-files)).

### 3. Build the images (optional)

```bash
./build-all.sh --with-core
```

If you skip this step, the images are pulled from Docker Hub. Building locally makes sure
the images match the checked-out sources.

### 4. Obtain the TLS certificate

```bash
./init-letsencrypt.sh
```

The script starts the front server with a temporary certificate, requests the Let's Encrypt
certificate and reloads nginx. When testing, set `staging=1` in the script to avoid the
Let's Encrypt rate limits.

### 5. Start the application

```bash
docker compose up -d
```

On the first start, Keycloak creates its database and imports the `fitlayout` realm, which
takes about a minute. Watch the progress with `docker compose logs -f keycloak`; the import
is finished when the log contains `Realm 'fitlayout' imported`.

### 6. Set up the administrators

1. Open `https://<host>/idp/admin/` and sign in with the temporary administrator
   (`KC_BOOTSTRAP_ADMIN_USERNAME` / `KC_BOOTSTRAP_ADMIN_PASSWORD` from `keycloak.env`).
2. In the `master` realm, create a permanent Keycloak administrator
   (*Users → Add user*, set a password under *Credentials*, assign the `admin` role under
   *Role mapping*). Sign in with it and delete the temporary account.
3. Open `https://<host>/browser/`, choose *Sign in* in the user menu and register your
   FitLayout account (*Register*).
4. In the Keycloak console, switch to the `fitlayout` realm, open *Users → (your account) →
   Role mapping → Assign role* and assign the `admin` realm role. Sign out of PageView and
   sign in again; the user menu now contains *Administration*.

### 7. Optional realm settings

In the Keycloak console (realm `fitlayout`):

* *Realm settings → Email* – check the SMTP settings with *Test connection*.
* *Realm settings → Login* – enable *Verify email* to require e-mail confirmation of new
  accounts, or disable *User registration* so that only administrators create accounts.
* *Authentication → registration* flow – enable the reCAPTCHA step against spam
  registrations (requires reCAPTCHA keys).
* *Realm settings → Themes* – customize the login pages.

## Migration from the previous version

The previous version used its own authentication services: `fitlayout-auth-server`
(jwt-auth-microservice) and `fitlayout-auth-gui` (AuthGUI, at `/auth`). Keycloak replaces
both. **User accounts are not migrated**: users register again in Keycloak. The FitLayout
repositories, including the anonymous (guest) ones, are kept.

### Before you start: repositories of the old accounts

FitLayout assigns repositories to their owners by the user name. The repositories of the
old accounts stay in the storage, and **a user who registers in Keycloak with the same name
as an old account gets access to that account's repositories**. Therefore, either delete the
repositories of the old accounts or reserve the old user names in Keycloak by creating
disabled users with these names. PageView lists all repositories with their owners under
*Administration → Repositories* (requires the `admin` role).

Until this cleanup is done, keep the registration closed (see step 6 below).

### Migration steps

Run the steps in the `docker-compose` directory.

1. **Back up the data**, i.e. the FitLayout repositories and the old user database:

   ```bash
   docker run --rm -v fitlayout-storage:/data -v "$PWD":/backup alpine \
       tar czf /backup/fitlayout-storage.tgz -C /data .
   docker run --rm -v fitlayout-authstorage:/data -v "$PWD":/backup alpine \
       tar czf /backup/fitlayout-authstorage.tgz -C /data .
   ```

2. **Update the sources.** The `AuthGUI` and `jwt-auth-microservice` submodules have been
   removed. Git leaves their directories in place, so remove them too:

   ```bash
   git pull
   git submodule sync
   git submodule update --init --recursive
   rm -rf ../AuthGUI ../jwt-auth-microservice
   ```

   If you have local changes in `FrontServer/default.conf` (e.g. a different host name),
   merge them into the new version. The `/jwt-auth` location has been removed, `/idp` is
   new and `/auth` now redirects to `/browser/`.

3. **Create the Keycloak configuration.** Do not run `init-config-files.sh` again, because it
   would overwrite the existing server configuration. Create the file manually instead:

   ```bash
   sudo mkdir -m 700 /opt/config/keycloak
   DBPASS=$(openssl rand -hex 24)
   ADMINPASS=$(openssl rand -hex 12)
   sed -e "s/^POSTGRES_PASSWORD=.*/POSTGRES_PASSWORD=$DBPASS/" \
       -e "s/^KC_DB_PASSWORD=.*/KC_DB_PASSWORD=$DBPASS/" \
       -e "s/^KC_BOOTSTRAP_ADMIN_PASSWORD=.*/KC_BOOTSTRAP_ADMIN_PASSWORD=$ADMINPASS/" \
       config-samples/keycloak.env | sudo tee /opt/config/keycloak/keycloak.env > /dev/null
   sudo chmod 600 /opt/config/keycloak/keycloak.env
   echo "Temporary Keycloak admin password: $ADMINPASS"
   ```

   Then edit `/opt/config/keycloak/keycloak.env`: check `KC_HOSTNAME` and
   `FITLAYOUT_PUBLIC_URL` and set the SMTP settings. You can reuse the `jwtauth.smtp.*`
   values from `/opt/config/fitlayout-auth-server/microprofile-config.properties`.

4. **Update the server configuration** `/opt/config/fitlayout-server/config.properties`.
   Add the issuer of the Keycloak tokens:

   ```properties
   mp.jwt.verify.issuer=https://layout.fit.vutbr.cz/idp/realms/fitlayout
   ```

   If you added any `mp.jwt.verify.*` lines for the old authentication server, remove
   them; the defaults in the image now point to Keycloak.

5. **Build the new images** (or pull them from Docker Hub):

   ```bash
   ./build-all.sh --with-core
   ```

6. **Start the new version** and remove the containers of the old authentication services:

   ```bash
   docker compose up -d --remove-orphans
   ```

   Wait until Keycloak has imported the realm (`docker compose logs -f keycloak`). Then:

   1. Sign in to `https://<host>/idp/admin/` with the temporary administrator and replace
      it with a permanent one (step 6.2 of the [fresh installation](#6-set-up-the-administrators)).
   2. If the old repositories have not been cleaned up yet, switch to the `fitlayout` realm
      and disable *Realm settings → Login → User registration*. Create your own FitLayout
      account there under *Users → Add user* (set a password under *Credentials*).
      Otherwise, register it in PageView as in step 6.3.
   3. Assign the `admin` realm role to your account (step 6.4).
   4. Optionally, adjust the realm settings (step 7 of the fresh installation).

   When the old repositories are cleaned up, enable the user registration again.

7. **Check the application.** Open `https://<host>/browser/`, sign in, create a test
   repository and check that it appears in your repository list. If you appear as the
   anonymous user after a successful sign-in, the server rejects the tokens, typically
   because of a wrong `mp.jwt.verify.issuer`. The server log
   (`docker compose logs backend-server`) then contains `CWWKS5523E` errors with the reason.

8. **Remove the old data** when everything works:

   ```bash
   docker volume rm fitlayout-authstorage
   docker image rm fitlayout/fitlayout-auth-server fitlayout/fitlayout-auth-gui
   sudo rm -rf /opt/config/fitlayout-auth-server /opt/shared/fitlayout-auth-server
   ```

### Rollback

To return to the previous version:

1. Check out the previous commit of this repository
   (`git checkout <commit> && git submodule update --init --recursive`).
2. Rebuild the images.
3. Remove the `mp.jwt.verify.issuer` line from the server configuration.
4. Run `docker compose up -d --remove-orphans`.

The old version needs the `fitlayout-authstorage` volume and the configuration in
`/opt/config/fitlayout-auth-server`, so do step 8 of the migration only after the new
version has been verified. Repositories created after the migration belong to the new
user names.

## Maintenance

* **Update:** run `git pull && git submodule update --init --recursive`, rebuild the images
  (`./build-all.sh --with-core`) and run `docker compose up -d`.
* **Keycloak upgrade:** back up the `fitlayout-keycloakdb` volume, change the image tag in
  `docker-compose.yml` and run `docker compose up -d keycloak`. Keycloak migrates the
  database automatically.
* **Realm changes:** `keycloak/fitlayout-realm.json` is imported only when the realm does not
  exist yet. To change the settings of a running installation, use the Keycloak console.
* **Backup:** the volumes `fitlayout-storage` and `fitlayout-keycloakdb` and the
  `/opt/config` directory.
