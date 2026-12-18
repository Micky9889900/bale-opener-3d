# Yarntown story source: generates scripts/story_data.gd and renders voices with Piper.
import json, os, subprocess, sys, re, concurrent.futures as cf
ROOT = '/workspace/bale-opener/game'
CAST = {
 'player': {'name': '{name}', 'role': 'Forklift Operator (you)', 'color': '#ffd21a', 'portrait': 'player'},
 'chief':  {'name': 'Chief Fernanda', 'role': 'Shift Chief - strict but fair', 'color': '#3fd4c8', 'portrait': 'chief'},
 'rui':    {'name': 'Rui Pinto', 'role': 'Rival Operator - the saboteur', 'color': '#b77bff', 'portrait': 'rival'},
 'boss':   {'name': 'Sr. Armando', 'role': 'Mill Owner - always yelling', 'color': '#ff5a4a', 'portrait': 'boss'},
 'bia':    {'name': 'Bia Sousa', 'role': 'Carding Operator - your ally', 'color': '#ff8fc8', 'portrait': 'helper'},
}
P, C, R, B, H = 'player', 'chief', 'rui', 'boss', 'bia'
# mood: '' normal, 'angry' (zoom + shake), 'sting' (drama sting), 'reveal' (flash + reveal sting), 'whisper'
SCENES = {
 'pre_1': {'act': 'ACT 1: THE NEW HIRE', 'lines': [
   (C, "Welcome to Fiação Teixeira, the heart of Yarntown. I'm Fernanda, your shift chief.", ''),
   (P, "{name}, reporting for duty! Where do I start?", ''),
   (C, "Bales from the truck, onto the opener line. Simple. Just don't drop them.", ''),
   (R, "Ha! Another rookie. I give him one week.", ''),
   (C, "Rui, back to work. {name}, show me what you've got.", '')]},
 'post_1': {'lines': [
   (C, "Not bad for a first day, {name}.", ''),
   (R, "Beginner's luck. Enjoy it while it lasts.", '')]},
 'pre_3': {'lines': [
   (B, "WHO is the new guy?!", 'angry'),
   (C, "Sr. Armando, this is {name}. He's quick.", ''),
   (B, "Quick? I want NUMBERS! Miss one quota and you're OUT!", 'angry'),
   (P, "Y-yes, sir!", '')]},
 'post_5': {'lines': [
   (H, "Psst. I'm Bia, from carding. Be careful with Rui.", 'whisper'),
   (H, "The last new guy quit after a week. Weird accidents kept happening.", 'whisper'),
   (P, "Accidents?", ''),
   (H, "Just... watch your bales.", 'sting')]},
 'pre_8': {'lines': [
   (R, "Operator of the Month pays a nice bonus, rookie.", ''),
   (R, "It's mine. It's always mine.", ''),
   (P, "May the best driver win.", ''),
   (R, "Oh, I will.", 'sting')]},
 'pre_10': {'lines': [
   (B, "Inspection day! The Lisbon buyers are watching my mill!", 'angry'),
   (B, "If this line stops even ONCE, heads will roll!", 'angry'),
   (C, "Stay calm, {name}. Keep the flow in the green.", '')]},
 'post_10': {'lines': [
   (B, "Hmph. The line held.", ''),
   (C, "Wait... someone loosened the opener belt before your shift.", 'sting'),
   (P, "Who would do that?", ''),
   (R, "Accidents happen, rookie...", 'whisper')]},
 'pre_11': {'act': 'ACT 2: RIVALS', 'lines': [
   (C, "Something smells wrong on this floor.", ''),
   (R, "Smells like a rookie about to fail.", ''),
   (H, "{name}! I saw Rui near your lane with a pallet!", 'sting'),
   (C, "If anything blocks you, clear it fast. And report it.", '')]},
 'post_12': {'lines': [
   (P, "A pallet in my lane again. That was no accident.", ''),
   (H, "Report him every time. Fernanda keeps a list.", '')]},
 'pre_15': {'lines': [
   (B, "Bad cotton in my blend?! WHO loaded the wrong bales?!", 'angry'),
   (R, "The rookie did, boss. I saw him.", ''),
   (P, "That's a lie!", ''),
   (B, "One more mistake and you are DONE!", 'angry')]},
 'post_15': {'lines': [
   (C, "I don't believe Rui. But I need proof, {name}.", ''),
   (P, "Then I'll get you proof.", '')]},
 'pre_18': {'lines': [
   (R, "Why so serious? It's just a job.", ''),
   (R, "Ha ha! Unless you lose it.", 'sting')]},
 'pre_20': {'lines': [
   (B, "Big order from Lisbon! Double chaos, no excuses!", 'angry'),
   (R, "Good luck... you'll need it.", ''),
   (H, "I'll keep my phone ready. If he tries something, I'll film it.", '')]},
 'post_20': {'lines': [
   (H, "I got him! Rui jamming the opener, on video!", 'sting'),
   (H, "Oh no... my battery died before it saved.", ''),
   (P, "So close!", ''),
   (R, "Looking for something, Bia?", 'whisper')]},
 'pre_23': {'lines': [
   (C, "The Operator of the Month vote is soon. You two are neck and neck.", ''),
   (R, "Not for long.", 'sting')]},
 'pre_25': {'lines': [
   (B, "Three complaints about you this month, {name}!", 'angry'),
   (P, "Sir, those were Rui's tricks!", ''),
   (B, "I don't want EXCUSES! Win this shift or clean out your locker!", 'angry')]},
 'post_25': {'lines': [
   (B, "...Fine. You stay. For now.", ''),
   (R, "Grr. Lucky again.", '')]},
 'pre_26': {'act': 'ACT 3: THE SABOTEUR', 'lines': [
   (C, "I installed a new camera above the stock area.", ''),
   (C, "Don't tell anyone. Just do your job.", 'whisper'),
   (P, "Got it, Chief.", '')]},
 'pre_28': {'lines': [
   (H, "Rui got a phone call from FioNorte. He sounded nervous.", 'sting'),
   (P, "FioNorte? The rival mill?", '')]},
 'pre_30': {'lines': [
   (B, "FIRE in my mill last night! Someone left the opener running!", 'angry'),
   (R, "It was {name}'s shift, boss.", ''),
   (C, "Then tonight {name} runs the boss shift. Let's see who is careless.", '')]},
 'post_30': {'lines': [
   (C, "The camera caught something. I need one more night to be sure.", 'sting')]},
 'pre_33': {'lines': [
   (R, "Hey rookie. Want to make some easy money?", 'whisper'),
   (R, "FioNorte pays well for bad days at this mill.", 'whisper'),
   (P, "Not a chance, Rui.", ''),
   (R, "Then you'll be the one who takes the blame.", 'sting')]},
 'post_35': {'lines': [
   (H, "I recorded that offer. All of it. Battery full this time!", ''),
   (P, "Bia, you're a legend.", '')]},
 'pre_38': {'lines': [
   (C, "Soon we show Sr. Armando everything.", ''),
   (C, "Rui will try something big. Be ready.", 'sting')]},
 'pre_40': {'lines': [
   (B, "Fernanda says she has PROOF of something. This better be good!", 'angry'),
   (C, "Run the shift, {name}. Watch the stock.", '')]},
 'post_40': {'lines': [
   (C, "Sr. Armando. Look at the camera footage.", 'reveal'),
   (B, "That's... RUI! Jamming my opener! Swapping my cotton!", 'angry'),
   (H, "And here he is taking money from FioNorte.", ''),
   (R, "I... I can explain!", ''),
   (B, "EXPLAIN IT TO THE POLICE! YOU ARE FIRED!", 'angry'),
   (B, "{name}... I was wrong about you.", '')]},
 'pre_41': {'act': 'ACT 4: SHOWDOWN', 'lines': [
   (B, "{name}, from today you are Lead Operator.", ''),
   (C, "Congratulations. Now the real work begins.", ''),
   (P, "I won't let you down.", '')]},
 'pre_43': {'lines': [
   (H, "Bad news. FioNorte hired Rui.", 'sting'),
   (H, "He drives their trucks now, and he still knows every gate in our yard.", '')]},
 'pre_45': {'lines': [
   (R, "Miss me? FioNorte wants your buyers.", ''),
   (R, "And I know every trick in this mill.", 'sting'),
   (P, "Then I'll beat you anyway.", '')]},
 'pre_48': {'lines': [
   (B, "FioNorte offered to buy my mill!", 'angry'),
   (B, "I said NEVER! But we need record numbers to keep our buyers!", 'angry')]},
 'pre_50': {'lines': [
   (C, "Rui keeps sneaking into our yard. Someone inside is helping him.", 'sting'),
   (P, "Inside? Who?", ''),
   (C, "Run the shift. We'll find out.", '')]},
 'post_50': {'lines': [
   (H, "It's the night guard! Rui paid him to open the gate!", 'reveal'),
   (B, "OUT! Both of them! Out of my yard!", 'angry')]},
 'pre_53': {'lines': [
   (C, "I'm retiring after this season, {name}.", ''),
   (C, "Sr. Armando needs a new chief. Prove it's you.", ''),
   (P, "Fernanda... I'll make you proud.", '')]},
 'pre_55': {'lines': [
   (R, "Final round, rookie. The Lisbon contract.", ''),
   (R, "FioNorte or Teixeira. Winner takes all.", 'sting'),
   (P, "Bring it on.", '')]},
 'pre_58': {'lines': [
   (B, "Every machine in Yarntown runs tomorrow.", ''),
   (B, "I never trusted anyone with my mill. Don't make me regret it.", '')]},
 'pre_60': {'lines': [
   (B, "This is it! The Lisbon buyers are HERE!", 'angry'),
   (R, "One last surprise for you, {name}!", ''),
   (H, "We've got your back! The whole mill does!", ''),
   (C, "Go get them.", 'sting')]},
 'post_60': {'lines': [
   (B, "A RECORD! The Lisbon contract is OURS!", 'reveal'),
   (B, "{name}... from today, you are the Chief of Fiação Teixeira.", ''),
   (R, "...Okay. You won, rookie. Fair and square.", ''),
   (C, "Here. My helmet. It suits you better.", ''),
   (H, "Party in the canteen tonight!", ''),
   (P, "Best. Job. Ever.", '')]},
}
BARKS = {
 'boss_what':   (B, "WHAT IS THIS?!"),
 'boss_lazy':   (B, "Are you SLEEPING on my time?!"),
 'boss_fail':   (B, "Pathetic! My grandmother drives faster!"),
 'boss_good':   (B, "Hmph. Not bad. Not bad at all."),
 'boss_great':  (B, "THAT is how my mill runs!"),
 'rui_laugh':   (R, "Ha ha ha! Too slow, rookie!"),
 'rui_oops':    (R, "Oops. My hand slipped."),
 'rui_caught':  (R, "Hey! I was just... looking!"),
 'rui_grr':     (R, "Grr! Next time, rookie!"),
 'chief_good':  (C, "Good work."),
 'chief_watch': (C, "Eyes open. Rui is up to something."),
 'bia_tip':     (H, "Psst! Rui is heading your way!"),
 'bia_block':   (H, "I stopped Rui's trick for you!"),
 'player_got':  (P, "Got you, Rui!"),
 'wh_order_truck': (C, "Out of stock? I'll call the supplier right now! Head to the warehouse dock."),
 'wh_truck_here':  (C, "The camion is at the dock! Unload the bales onto the right racks."),
 'wh_wrong_mat':   (B, "Wrong fibre on my line?! Check the order board!"),
 'wh_perfect_mix': (C, "Perfect blend laydown! That is how a real mill runs."),
 'wh_labels_swap': (C, "Watch out! Rui swapped the rack labels in the warehouse!"),
}
VOICE = {
 'player': dict(model='/workspace/voices/en_US-ryan-high.onnx', ls=0.95, pitch=1.0, boss=False),
 'chief':  dict(model='/workspace/voice/en_US-kristin-medium.onnx', ls=0.98, pitch=1.0, boss=False),
 'rui':    dict(model='/workspace/angrydonkey/tts/en_US-joe-medium.onnx', ls=0.9, pitch=1.07, boss=False),
 'boss':   dict(model='/workspace/angrydonkey/tts/en_US-norman-medium.onnx', ls=0.95, pitch=0.92, boss=True),
 'bia':    dict(model='/workspace/voice/en_US-ljspeech-high.onnx', ls=0.9, pitch=1.1, boss=False),
}
# Voiced versions of lines that show {name}: the audio uses a nickname so any chosen name works.
SPOKEN = {
 '{name}, reporting for duty! Where do I start?': 'Rookie, reporting for duty! Where do I start?',
 'Rui, back to work. {name}, show me what you\'ve got.': 'Rui, back to work. Rookie, show me what you\'ve got.',
 'Not bad for a first day, {name}.': 'Not bad for a first day, rookie.',
 'Sr. Armando, this is {name}. He\'s quick.': 'Senhor Armando, this is our new operator. He\'s quick.',
 'Stay calm, {name}. Keep the flow in the green.': 'Stay calm, kid. Keep the flow in the green.',
 '{name}! I saw Rui near your lane with a pallet!': 'Hey! I saw Rui near your lane with a pallet!',
 'I don\'t believe Rui. But I need proof, {name}.': 'I don\'t believe Rui. But I need proof.',
 'Three complaints about you this month, {name}!': 'Three complaints about you this month!',
 'It was {name}\'s shift, boss.': 'It was the new guy\'s shift, boss.',
 'Then tonight {name} runs the boss shift. Let\'s see who is careless.': 'Then tonight our new operator runs the boss shift. Let\'s see who is careless.',
 'Run the shift, {name}. Watch the stock.': 'Run the shift, kid. Watch the stock.',
 '{name}... I was wrong about you.': 'Kid... I was wrong about you.',
 '{name}, from today you are Lead Operator.': 'From today, you are Lead Operator.',
 'I\'m retiring after this season, {name}.': 'I\'m retiring after this season.',
 'One last surprise for you, {name}!': 'One last surprise for you, rookie!',
 '{name}... from today, you are the Chief of Fia\u00e7\u00e3o Teixeira.': 'From today, you are the Chief of Fia\u00e7\u00e3o Teixeira.',
}

def tts_text(t):
    t = SPOKEN.get(t, t)
    t = t.replace('Fiação', 'Fee-a-sow').replace('Sr.', 'Senhor').replace('FioNorte', 'Fio Norte').replace('Teixeira', 'Tay shay rah')
    t = t.replace('Bia', 'Bee-ah').replace('...', ', ')
    return t.lower() if t.isupper() else re.sub(r'\b([A-Z]{2,})\b', lambda m: m.group(1).capitalize(), t)
def render(job):
    lid, who, text, mood = job
    v = VOICE[who]
    out = f'{ROOT}/story/voice/{lid}.ogg'
    only = [a.split('=',1)[1].split(',') for a in sys.argv if a.startswith('--only=')]
    if only and lid not in only[0]:
        return lid
    if os.path.exists(out) and '--force' not in sys.argv:
        return lid
    wav = f'/tmp/yt_voice/{lid}.wav'
    subprocess.run(['/home/box/.local/bin/piper', '-m', v['model'], '--length-scale', str(v['ls']), '--noise-scale', '0.8' if v['boss'] else '0.667', '-f', wav], input=tts_text(text).encode(), check=True, capture_output=True)
    p = v['pitch']
    f = []
    if p != 1.0:
        f.append(f'asetrate=22050*{p},aresample=22050,atempo={1/p:.4f}')
    if v['boss']:
        f.append('acompressor=threshold=-24dB:ratio=8:attack=5:release=60:makeup=10')
        f.append('aecho=0.8:0.5:35:0.22')
    elif mood == 'whisper':
        f.append('highpass=f=300')
    f.append('loudnorm=I=-15:TP=-1.5' if not v['boss'] else 'loudnorm=I=-11:TP=-1.0')
    f.append('silenceremove=start_periods=1:start_threshold=-45dB')
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-af', ','.join(f), '-ac', '1', '-ar', '22050', '-c:a', 'libvorbis', '-q:a', '1', out], check=True)
    return lid
def gd(v):
    return json.dumps(v, ensure_ascii=False)
if __name__ == '__main__':
    os.makedirs(f'{ROOT}/story/voice', exist_ok=True); os.makedirs('/tmp/yt_voice', exist_ok=True)
    jobs = []
    scenes = {}
    for k, s in SCENES.items():
        ls = []
        for i, (who, text, mood) in enumerate(s['lines']):
            lid = f'{k}_{i}'
            jobs.append((lid, who, text, mood))
            ls.append({'who': who, 'text': text, 'mood': mood, 'voice': lid})
        scenes[k] = {'act': s.get('act', ''), 'lines': ls}
    barks = {}
    for k, (who, text) in BARKS.items():
        jobs.append((k, who, text, ''))
        barks[k] = {'who': who, 'text': text, 'voice': k}
    if '--novoice' not in sys.argv:
        with cf.ThreadPoolExecutor(4) as ex:
            for r in ex.map(render, jobs):
                pass
    with open(f'{ROOT}/scripts/story_data.gd', 'w') as fh:
        fh.write('class_name StoryData\n# Generated by story_src/story.py - do not edit by hand.\n\n')
        fh.write('const CAST := ' + gd(CAST) + '\n\n')
        fh.write('const SCENES := ' + gd(scenes) + '\n\n')
        fh.write('const BARKS := ' + gd(barks) + '\n')
    print('lines', len(jobs))
