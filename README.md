# Explorer les données de DVF (Demandes de Valeur Foncière)

La base de données DVF recense les mutations à titre onéreux (vente, vente en l'état futur d'achèvement, vente terrain à bâtir, échange, adjudication, expropriation) advenues les 5 dernières années. 

L'application https://app.dvf.etalab.gouv.fr prend appui sur ces données et propose de visualiser les transactions à la maille de la parcelle cadastrale. Elle a été développée par l'équipe de la [mission Etalab](http://www.etalab.gouv.fr/).

Nous lirons volontiers vos suggestions d'amélioration. 

Les données de Mayotte ainsi que de l'Alsace et de la Moselle sont manquantes car gérées par le Livre Foncier et non par la DGFiP

Une API développée par Christian Quest est disponible [ici](http://api.cquest.org/dvf), avec sa [documentation](http://data.cquest.org/dgfip_dvf/LISEZ_MOI.txt).

## Fork : historique complet 2014 → 2025

L'application officielle n'expose que les 5 dernières années, parce que c'est ce que
la DGFiP publie : l'article L112 A du LPF impose une fenêtre glissante, et chaque
mise à jour d'avril retire le millésime le plus ancien de `files.data.gouv.fr`.
En pratique les données de 2014 à 2020 ne sont plus téléchargeables nulle part sur
data.gouv.fr — les ressources correspondantes renvoient un 404, alors même que la
page https://cadastre.data.gouv.fr/dvf continue de les lister.

Ce fork reconstitue la série complète depuis l'ouverture de la Base :

| Période | Source | Nature |
|---|---|---|
| 2014 → 2020 | miroir [OpenDataArchives](https://files.opendatarchives.fr/cadastre.data.gouv.fr/data/etalab-dvf/2021-04/csv/), millésime `2021-04` | archive figée |
| 2021 → 2025 | [`files.data.gouv.fr/geo-dvf/latest`](https://files.data.gouv.fr/geo-dvf/latest/csv/) | millésime courant |

Les deux sources sortent du même pipeline Etalab et partagent le **même schéma à
40 colonnes**, déjà géolocalisé : aucun retraitement ni géocodage n'est nécessaire,
la concaténation est directe. Le tout représente **41,3 millions de lignes**.

### Limites à connaître

- **Mélange de millésimes.** Les années 2014-2020 sont figées à l'état d'avril 2021.
  La DGFiP corrige ses données rétroactivement à chaque publication ; ces corrections
  n'ont jamais été diffusées pour ces années puisqu'elles étaient déjà sorties de la
  fenêtre glissante. Elles sont donc légèrement moins à jour que 2021-2025.
- **Discontinuité de volume.** On passe de ~3,5 M de lignes/an avant 2020 à ~4,7 M
  en 2021. Une partie s'explique par le marché (2021 est un record historique), mais
  pas nécessairement toute : ne pas interpréter une rupture de série à cet endroit
  sans vérification.
- **2020 est une année creuse** (2,46 M de lignes) pour cause de confinements.
- Comme en amont, l'Alsace, la Moselle et Mayotte restent absentes (Livre Foncier).

### Démarrage rapide

Le `build_db.sh` d'origine suppose un Ubuntu avec un PostgreSQL système et `sudo`.
Une stack Docker est fournie pour un usage local :

```bash
docker compose build
./db/load_local.sh
docker compose up -d app
```

L'application est alors servie sur http://localhost:5000. Le chargement télécharge
~2,3 Go compressés (~12 Go décompressés) et prend un temps notable, l'essentiel
étant la construction des index.

## Installation

### 1- Pré-requis

Il faut un serveur Linux (ici, nous prendrons Ubuntu 18.04 comme exemple)

### 2- Récupération du dépôt
```bash
$ git clone https://github.com/etalab/DVF-app
$ cd DVF
```

### 3- Installation minimale : pour développer l'interface utilisateur seule (Front End)

Pour participer au développement de l'interface utilisateur, il n'est pas nécessaire d'installer Python et PostgreSQL.

- [Node.js](https://nodejs.org) 8 ou supérieur
```bash
$ sudo apt-get update && sudo apt install nodejs
$ nodejs -v
v8.10.0 
```

- [yarn](https://yarnpkg.com)
```bash
$ curl -sS https://dl.yarnpkg.com/debian/pubkey.gpg | sudo apt-key add -
$ echo "deb https://dl.yarnpkg.com/debian/ stable main" | sudo tee /etc/apt/sources.list.d/yarn.list
$ sudo apt-get update && sudo apt-get install yarn
$ yarn --version
1.15.2
```

Un script [Node.js](https://nodejs.org) permet de servir l'interface et de faire proxy vers l'API de production.

installation des dépendances Node.js
```bash
$ yarn
```

Démarrage du serveur Web (port 3000 par défaut)
```bash
$ yarn start
```

### 4- Suite de l'installation : pour développer l'ensemble de l'application  (Full Stack: Back End + Front End)

PostgreSQL
```bash
$ sudo apt-get update && sudo apt install postgresql-10
$ psql -V
psql (PostgreSQL) 10.7 (Ubuntu 10.7-0ubuntu0.18.04.1)
```

Creation de la base de données et import des données :

Le script commence par créer une base de données PostgreSQL et une table, puis télécharge les données DVF retraitées par Etalab, disponibles [ici](https://github.com/etalab/dvf/). Enfin quelques post-traitements sont effectués (traitement de quelques minutes).

```bash
$ sh db/build_db.sh
```

Configuration de l'accès à la base de données

Dans la commande ci-dessous, remplacer <YOUR PASSWORD> par votre mot de passe.
```bash
$ sudo -u postgres psql
postgres=# \password postgres
Enter new password: <YOUR PASSWORD>
Enter it again: <YOUR PASSWORD>
postgres=# \q

$ echo -e "postgres\n<YOUR PASSWORD>\nlocalhost" > config.csv
```

Installation des packages pythons :
```bash
$ sudo apt-get update && sudo apt install python3
$ sudo update-alternatives --install /usr/bin/python python /usr/bin/python3 10
$ sudo apt install libpq-dev python-dev
$ sudo apt install python3-psycopg2 python3-flask python3-pandas python3-sqlalchemy python3-psycopg2
```

Démarrage du serveur Web (port 5000 par défaut)

```bash
$ python app.py
```

### Configuration

Certains paramètres peuvent être écrasés au moyen d'un fichier `.env`. Le fichier `.env.sample` est fourni en exemple.

### Re-générer le fichier `communes-mapping.json`

```
yarn build-communes-mapping
```
