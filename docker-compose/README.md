FitLayout/2 - Docker Compose
============================

(c) 2015-2021 Radek Burget (burgetr@fit.vutbr.cz)

This docker compose bundle consists of the following images:

* fitlayout/fitlayout-server
* fitlayout/fitlayout-frontend
* fitlayout/fitlayout-auth-server
* fitlayout/fitlayout-auth-gui
* quay.io/keycloak/keycloak + postgres (identity provider, being introduced
  as a replacement of fitlayout-auth-server and fitlayout-auth-gui)

Dependencies:

* fitlayout/fitlayout-core

## Installation

1. Clone repository and update submodules

```bash
git clone https://github.com/FitLayout/docker-images.git
cd docker-images
git submodule update --init
cd docker-compose
```

2. Prepare auth-server configuration

```bash
mkdir -p /opt/config/fitlayout-auth-server
cp ../jwt-auth-microservice/src/main/resources/META-INF/microprofile-config.properties.example /opt/config/fitlayout-auth-server/microprofile-config.properties
```

Alternatively, run `sudo ./init-config-files.sh` which creates all the configuration
files in `/opt/config` including `/opt/config/keycloak/keycloak.env` with generated
database and Keycloak admin passwords. Review `KC_HOSTNAME`, `FITLAYOUT_PUBLIC_URL`
and the SMTP settings in that file.

3. Build images locally (Optional, if you skip this step, the images will be pulled from Docker Hub)

```bash
./build-all.sh --with-core
```

4. Initialize Let's Encrypt

```bash
./init-letsencrypt.sh
```

5. Start-up the containers 

```bash
docker-compose up
```

## Keycloak

Keycloak runs under the `/idp` path of the front server (`https://<host>/idp/`).
On the first start it imports the `fitlayout` realm from `keycloak/fitlayout-realm.json`
(roles `user`/`admin`, self-registration, password reset, public client `fitlayout-web`
with PKCE and the `microprofile-jwt` scope providing the `upn` and `groups` claims used by
the FitLayout server). If the realm already exists, the import is skipped, so later changes
have to be made in the admin console.

After the first start:

1. Log in to `https://<host>/idp/admin/` with the temporary admin account from `keycloak.env`
   and create a permanent admin account in the `master` realm.
2. In the `fitlayout` realm, assign the `admin` realm role to FitLayout administrators.
3. Optionally enable reCAPTCHA in *Authentication → registration flow*.
