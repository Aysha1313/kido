import json
import re

def get_suit(card): 
    if not card or '_' not in card: return None
    c = re.sub(r'<[^>]*>', '', str(card)).strip()
    return c.split('_')[0]

with open('assets/levels.json', 'r') as f:
    data = json.load(f)

suit_to_int = {'S': 0, 'H': 1, 'D': 2, 'C': 3}
trump_map = {}

for lg in data:
    if not isinstance(lg, list): continue
    for p in lg:
        if isinstance(p, dict) and p.get('IsTrumpGame'):
            pid = p.get('Id')
            hint = p.get('Hint', '')
            
            # 1. Try Hint
            match = re.search(r'([HSDC])-', hint)
            if match:
                trump_map[pid] = suit_to_int[match.group(1)]
                continue
                
            # 2. Try HowToPlay
            h2p_str = p.get('HowToPlay', '')
            found = False
            if '"suite":"T"' in h2p_str or '"suite":"T*"' in h2p_str:
                try:
                    h2p = json.loads(h2p_str)
                    sols = p.get('Solutions', [])[0]
                    start = p.get('StartingSide', 'S')
                    # This requires tracking who leads each trick.
                    # Since we don't have full tracking here, we can just extract the T value and search Solutions!
                    # Actually, we can just look for the card value in Solutions.
                    for trick in h2p:
                        if not isinstance(trick, list): continue
                        for slot in trick:
                            if isinstance(slot, dict) and (slot.get('suite') == 'T' or slot.get('suite') == 'T*'):
                                val = slot.get('value')
                                # find a card in Solutions with this value
                                # Since we know it's a T, it must be the ONLY card with this value? No.
                                # But we can check if it's unique among the suits.
                                possible_suits = set()
                                for hand in sols:
                                    for c in hand:
                                        c_clean = re.sub(r'<[^>]*>', '', str(c)).strip()
                                        if c_clean.split('_')[1] == str(val):
                                            possible_suits.add(c_clean.split('_')[0])
                                if len(possible_suits) == 1:
                                    trump_map[pid] = suit_to_int[list(possible_suits)[0]]
                                    found = True
                                    break
                        if found: break
                except Exception as e:
                    pass
            
            if found: continue
            
            # 3. Default to Spades
            trump_map[pid] = 0

print("final Map<int, int> predefinedTrumpSuits = {")
for pid, t in sorted(trump_map.items()):
    print(f"  {pid}: {t},")
print("};")
