import json
import re

def get_suit(card): 
    if not card or '_' not in card: return None
    c = re.sub(r'<[^>]*>', '', str(card)).strip()
    return c.split('_')[0]

def get_rank(card):
    if not card or '_' not in card: return 0
    c = re.sub(r'<[^>]*>', '', str(card)).strip()
    r = c.split('_')[1]
    return 14 if r=='A' else 13 if r=='K' else 12 if r=='Q' else 11 if r=='J' else int(r)

side_map = {'S':0, 'W':1, 'N':2, 'E':3}

def simulate_game(sol, start_side, trump_suit):
    hands = [list(sol[i]) for i in range(4)]
    leader = start_side
    num_tricks = len(sol[0])
    
    for trick_idx in range(num_tricks):
        cards = {i: sol[i][trick_idx] for i in range(4) if sol[i]}
        if len(cards) < 4: return False
        
        lead_card = cards[leader]
        lead_suit = get_suit(lead_card)
        
        for i in range(4):
            if i == leader: continue
            played_card = cards[i]
            played_suit = get_suit(played_card)
            if played_suit != lead_suit:
                for remaining_card in hands[i][trick_idx:]:
                    if get_suit(remaining_card) == lead_suit:
                        return False # Invalid simulation!
        
        best_player = leader
        best_rank = get_rank(lead_card)
        best_is_trump = (lead_suit == trump_suit)
        
        for i in range(1, 4):
            player = (leader + i) % 4
            c = cards[player]
            s = get_suit(c)
            r = get_rank(c)
            
            is_trump = (s == trump_suit)
            if is_trump and not best_is_trump:
                best_player = player
                best_rank = r
                best_is_trump = True
            elif is_trump and best_is_trump:
                if r > best_rank:
                    best_player = player
                    best_rank = r
            elif s == lead_suit and not best_is_trump:
                if r > best_rank:
                    best_player = player
                    best_rank = r
                    
        leader = best_player
        
    return True

with open('assets/levels.json', 'r') as f:
    data = json.load(f)

puzzles = []
for lg in data:
    if isinstance(lg, list):
        puzzles.extend([p for p in lg if isinstance(p, dict) and p.get('IsTrumpGame')])

suits = ['S', 'H', 'D', 'C', 'NT']
results = {}
for p in puzzles:
    sols = p.get('Solutions')
    if not sols: continue
    sol = sols[0]
    if len(sol) != 4 or len(sol[0]) == 0: continue
    start = side_map.get(p.get('StartingSide', 'S'), 0)
    
    valid_trumps = []
    for t in suits:
        if simulate_game(sol, start, t):
            valid_trumps.append(t)
            
    results[p.get('Id')] = valid_trumps

print("Total IsTrumpGame puzzles:", len(results))
print("Exactly 1 valid trump:", sum(1 for v in results.values() if len(v) == 1))
print("Multiple valid trumps:", sum(1 for v in results.values() if len(v) > 1))

multiple = {k: v for k, v in results.items() if len(v) > 1}
for pid, trumps in list(multiple.items())[:10]:
    print(f"ID {pid} -> {trumps}")

