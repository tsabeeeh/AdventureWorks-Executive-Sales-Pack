#!/usr/bin/env python3
"""Build the local DuckDB copy of the AdventureWorks DW extract.

Reads the eleven table extracts from data/ (pipe-delimited SQL Server bcp
exports already converted to CSV with headers) and loads them into the aw
schema as all-text columns, mirroring the staging step in sql/server/.
Get the data with data/pull_adventureworks.sh.
"""
import argparse, glob, os
import duckdb
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DB = os.path.join(HERE, 'build', 'aw.duckdb')

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--data-dir', default=os.path.join(HERE, 'data'))
    ap.add_argument('--db', default=DB)
    args = ap.parse_args()
    os.makedirs(os.path.dirname(args.db), exist_ok=True)
    if os.path.exists(args.db):
        os.remove(args.db)
    con = duckdb.connect(args.db)
    con.execute('CREATE SCHEMA aw')
    for f in sorted(glob.glob(os.path.join(args.data_dir, '*.csv'))):
        t = os.path.basename(f)[:-4].lower()
        con.execute("CREATE TABLE aw.%s AS SELECT * FROM read_csv(?, header=true, all_varchar=true)" % t, [f])
        print(t, con.execute('SELECT COUNT(*) FROM aw.%s' % t).fetchone()[0])
    con.close()

if __name__ == '__main__':
    main()
