A="--w 3456 --h 1440 --fov 40 --s 72"
v/bin/python cove.py $A --light sky --out F_storm > F_storm.log 2>&1
v/bin/python cove.py $A --light fire --out F_fire > F_fire.log 2>&1
v/bin/python cove.py $A --light sky --sky umhlanga_sunrise --turn=-120 --out F_first > F_first.log 2>&1
v/bin/python cove.py $A --light sky --sky qwantani_moonrise_puresky --turn=-150 --out F_clear > F_clear.log 2>&1
v/bin/python cove.py $A --light sky --sky kloppenheim_07_puresky --turn=-150 --sky_k .8 --mode snow --out F_snow > F_snow.log 2>&1
v/bin/python cove.py $A --light fire --mode snow --out F_fire_snow > F_fire_snow.log 2>&1
echo done > F_done
