import json

with open('assets/levels.json', 'r') as f:
    data = json.load(f)

trump_games = 0
has_t = 0
no_t = []

for lg in data:
    if not isinstance(lg, list): continue
    for p in lg:
        if isinstance(p, dict) and p.get('IsTrumpGame'):
            trump_games += 1
            h2p = p.get('HowToPlay', '')
            if '"suite":"T"' in h2p or '"suite":"T*"' in h2p:
                has_t += 1
            else:
                no_t.append(p)

print(f"Total Trump Games: {trump_games}")
print(f"Has 'T' in HowToPlay: {has_t}")
print(f"No 'T': {len(no_t)}")

for p in no_t[:5]:
    print(f"ID {p.get('Id')} Hint: {p.get('Hint')} H2P: {p.get('HowToPlay')}")
