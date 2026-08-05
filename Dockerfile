# app.py date de l'ère pandas 1.x / SQLAlchemy 1.x : `pd.set_option('precision', 0)`
# a disparu en pandas 2.0 et `read_sql` a changé de comportement en SQLAlchemy 2.0.
# On épingle donc les versions plutôt que de réécrire l'API.
FROM python:3.11-slim

WORKDIR /app

RUN apt-get update \
    && apt-get install -y --no-install-recommends libpq5 \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app.py .
COPY static ./static

# app.py lit ses paramètres de connexion dans config.csv (4 lignes :
# utilisateur, mot de passe, hôte, base). On le génère au démarrage à partir
# des variables d'environnement pour ne pas versionner de secret.
COPY docker-entrypoint.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

EXPOSE 5000
ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "4", "--timeout", "120", "app:app"]
