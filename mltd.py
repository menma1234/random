#!/usr/bin/env python3

max_stamina_used = 4500

stamina = 450
tokens_per_song = 1071
tokens_per_event_song = 180
event_song_points = 537

for num_boost_non_event in range(0, 11):
    num_boost_event = 10 - num_boost_non_event
    
    stamina_used = 450 * num_boost_non_event
    tokens = num_boost_non_event * tokens_per_song * 2
    points = tokens
    
    tokens -= num_boost_event * tokens_per_event_song * 4
    points += num_boost_event * event_song_points * 4 * 2
    
    normal_event_plays = 0
    if tokens < 0:
        stamina_used += abs(tokens) / tokens_per_song * stamina
        points += abs(tokens)
    else:
        points += tokens / tokens_per_event_song * event_song_points
        normal_event_plays = tokens / tokens_per_event_song
    
    print(f"Boosted ticket plays: {num_boost_non_event}")
    print(f"Boosted event plays (4x): {num_boost_event}")
    print(f"Normal event plays (1x): {normal_event_plays}")
    print(f"Points: {points}")
    print(f"Stamina: {stamina_used}")
    print(f"Points/stamina: {points / stamina_used}")
    print()
    
    tokens = (max_stamina_used - stamina_used) / stamina * tokens_per_song
    points += tokens
    normal_event_plays += tokens / tokens_per_event_song
    points += tokens / tokens_per_event_song * event_song_points
    print(f"Normalized normal event plays (1x): {normal_event_plays}")
    print(f"Normalized points: {points}")
    print(f"Normalized stamina: {max_stamina_used}")
    print(f"Nomrmalized points/stamina: {points / max_stamina_used}")
    
    print()
    print("-" * 10)
    print()
