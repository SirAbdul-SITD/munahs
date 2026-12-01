"""Builds assets/data/pantry_words.json for Whiskword.

Source: Princeton WordNet 3.0 (via NLTK) for the kitchen/food taxonomy,
filtered by everyday frequency from the `wordfreq` library, then a hand
review list removes anything obscure, ambiguous, or off-theme.

Run:  NLTK_ALLOW_PROXIED_URLOPEN=1 python3 tool/build_words.py
"""
import json
import os
import sys

import nltk
from nltk.corpus import wordnet as wn
from wordfreq import zipf_frequency

nltk.download("wordnet", quiet=True)

# Shelf name shown to the player -> WordNet roots whose hyponyms we harvest.
SHELVES = {
    "Fruit": ["edible_fruit.n.01", "berry.n.01", "citrus.n.01", "banana.n.01"],
    "Vegetable": ["vegetable.n.01", "root_vegetable.n.01", "legume.n.03"],
    "Herb or spice": ["herb.n.02", "spice.n.02", "flavorer.n.01", "condiment.n.01"],
    "Bakery": ["baked_goods.n.01", "flour.n.01", "sweetening.n.01", "leaven.n.01"],
    "Dairy": ["dairy_product.n.01", "egg.n.02"],
    "Pantry staple": ["grain.n.02", "edible_nut.n.01", "pasta.n.02", "edible_seed.n.01", "oil.n.03",
                      "starches.n.01", "cassava.n.01", "cereal.n.01", "salt.n.02"],
    "Kitchen tool": ["kitchen_utensil.n.01", "cutlery.n.02", "cooking_utensil.n.01", "tableware.n.01",
                     "crockery.n.01", "knife.n.01", "jar.n.01", "ladle.n.01", "strainer.n.01", "tongs.n.01",
                     "spatula.n.01", "tray.n.01", "jug.n.01", "mug.n.04", "napkin.n.01", "apron.n.01",
                     "funnel.n.02", "mortar.n.03", "pestle.n.03", "pan.n.01", "drinking_vessel.n.01"],
    "Kitchen fixture": ["kitchen_appliance.n.01", "home_appliance.n.01", "cupboard.n.01", "pantry.n.01", "sink.n.01"],
}

# Words removed after reading the candidate list: obscure, double meanings
# that confuse the clue, drinks, or things that are not really kitchen items.
REJECT = set(sys.argv[1:]) | set(open(os.path.join(os.path.dirname(__file__), "rejected_words.txt")).read().split())

MIN_ZIPF = 2.4

# Where WordNet files a word under a shelf a cook would not expect.
SHELF_FIX = {
    "cumin": "Herb or spice", "cayenne": "Herb or spice", "mustard": "Herb or spice",
    "tea": "Pantry staple", "sugar": "Bakery", "honey": "Pantry staple", "syrup": "Pantry staple",
    "olive": "Fruit", "blender": "Kitchen fixture", "mixer": "Kitchen fixture", "juicer": "Kitchen fixture",
    "molasses": "Bakery", "treacle": "Bakery",
}


def harvest(root_name):
    root = wn.synset(root_name)
    for syn in root.closure(lambda s: s.hyponyms()):
        yield syn
    yield root


def main():
    seen = {}
    for shelf, roots in SHELVES.items():
        for root in roots:
            for syn in harvest(root):
                for lemma in syn.lemmas():
                    w = lemma.name()
                    if not w.isalpha() or not w.islower():
                        continue  # multi-word, hyphenated, or a capitalised proper noun
                    if not 3 <= len(w) <= 8:
                        continue
                    if w in REJECT or w in seen:
                        continue
                    if zipf_frequency(w, "en") < MIN_ZIPF:
                        continue
                    seen[w] = SHELF_FIX.get(w, shelf)
    words = [{"word": w.upper(), "shelf": s} for w, s in sorted(seen.items())]
    out = os.path.join(os.path.dirname(__file__), "..", "assets", "data", "pantry_words.json")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w") as fh:
        json.dump({"source": "Princeton WordNet 3.0 + wordfreq, hand reviewed", "words": words}, fh, indent=1)
    by = {}
    for e in words:
        by.setdefault(e["shelf"], []).append(e["word"].lower())
    for s, ws in by.items():
        print(f"\n## {s} ({len(ws)})\n" + " ".join(ws))
    print("\nTOTAL", len(words))


if __name__ == "__main__":
    main()
