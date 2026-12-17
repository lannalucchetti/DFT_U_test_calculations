import sqlite3
import ase
from pathlib import Path
from ase.db import connect
from ase.io import write

dbfile = Path('/home/lanna/PycharmProjects/DFT_U_test_calculations/MPc_BEEF_libvdwxc.db')

db = connect(dbfile)
count = db.count()
print(count)


for row in db.select(natoms="57"):
   # atoms = row.toatoms()
    selcount = db.count()
    #print(atoms)
    print(selcount)

