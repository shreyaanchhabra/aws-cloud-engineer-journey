import os

import pymysql
from flask import Flask, jsonify, request

app = Flask(__name__)
VERSION = "2.1"


def get_connection():
    # All of these are injected by the ECS task definition.
    # DB_USER and DB_PASSWORD come from Secrets Manager at runtime.
    return pymysql.connect(
        host=os.environ["DB_HOST"],
        user=os.environ["DB_USER"],
        password=os.environ["DB_PASSWORD"],
        database=os.environ.get("DB_NAME", "propertylite"),
        cursorclass=pymysql.cursors.DictCursor,
        connect_timeout=5,
    )


def load_properties(city=None, listing_id=None):
    sql = "SELECT * FROM rets_property"
    params = []
    if listing_id:
        sql += " WHERE L_ListingID = %s"
        params.append(listing_id)
    elif city:
        sql += " WHERE LOWER(L_City) = LOWER(%s)"
        params.append(city)
    sql += " ORDER BY L_ListingID LIMIT 50"
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            return cur.fetchall()
    finally:
        conn.close()


@app.route("/health")
def health():
    return jsonify(status="ok", version=VERSION)


@app.route("/properties")
def list_properties():
    return jsonify(load_properties(city=request.args.get("city")))


@app.route("/properties/<listing_id>")
def get_property(listing_id):
    rows = load_properties(listing_id=listing_id)
    if not rows:
        return jsonify(error="not found"), 404
    return jsonify(rows[0])


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
