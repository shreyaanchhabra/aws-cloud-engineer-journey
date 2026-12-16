"""One-off database jobs, run inside the VPC as an ECS task.

  python3 db_tool.py seed                        create the table, load the CSV if empty
  python3 db_tool.py count
  python3 db_tool.py delete R100234
  python3 db_tool.py copy-back R100234 <host>    copy one row from a restored database
"""
import csv
import os
import sys

import pymysql

COLUMNS = ["L_ListingID", "L_City", "L_Keyword2", "LM_Dec_3",
           "LM_Int2_3", "L_SystemPrice", "L_Status"]
INSERT = "INSERT INTO rets_property ({}) VALUES ({})".format(
    ", ".join(COLUMNS), ", ".join(["%s"] * len(COLUMNS)))


def connect(host=None):
    return pymysql.connect(
        host=host or os.environ["DB_HOST"],
        user=os.environ["DB_USER"],
        password=os.environ["DB_PASSWORD"],
        database=os.environ.get("DB_NAME", "propertylite"),
        connect_timeout=10,
        autocommit=True,
    )


def count(cur):
    cur.execute("SELECT COUNT(*) FROM rets_property")
    return cur.fetchone()[0]


def main(args):
    command = args[0]
    with connect() as conn, conn.cursor() as cur:
        if command == "seed":
            cur.execute("SHOW TABLES LIKE 'rets_property'")
            if not cur.fetchone():
                cur.execute("""CREATE TABLE rets_property (
                    L_ListingID VARCHAR(20) PRIMARY KEY,
                    L_City VARCHAR(100),
                    L_Keyword2 INT,
                    LM_Dec_3 DECIMAL(4,1),
                    LM_Int2_3 INT,
                    L_SystemPrice INT,
                    L_Status VARCHAR(30),
                    INDEX idx_city (L_City))""")
            if count(cur) == 0:
                with open("rets_property_sample.csv", newline="") as f:
                    rows = [[r[c] for c in COLUMNS] for r in csv.DictReader(f)]
                cur.executemany(INSERT, rows)
            print("rows:", count(cur))
        elif command == "count":
            print("rows:", count(cur))
        elif command == "delete":
            print("deleted:", cur.execute(
                "DELETE FROM rets_property WHERE L_ListingID = %s", (args[1],)))
        elif command == "copy-back":
            with connect(args[2]) as source, source.cursor() as scur:
                scur.execute("SELECT {} FROM rets_property WHERE L_ListingID = %s".format(
                    ", ".join(COLUMNS)), (args[1],))
                row = scur.fetchone()
            if row is None:
                sys.exit("row not found in restored database")
            cur.execute(INSERT, row)
            print("restored:", args[1])
        else:
            sys.exit(__doc__)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
