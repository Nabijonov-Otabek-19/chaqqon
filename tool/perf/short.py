import json, sys
for line in sys.stdin:
    if 'BENCH {' in line:
        d = json.loads(line.split('BENCH ', 1)[1])
        print(f"{d['run']}: {d['scene_fps']} fps | kadr {d['scene_period_ms']} | {d['target']} {d['aa']} {d['tier']}\n"
              f"    build {d['build_ms']} | raster {d['raster_ms']} | encode {d['encode_ms']}")
    elif 'pass' in line or 'yuklash' in line or 'xcept' in line or '===' in line:
        print('   ', line.strip())
