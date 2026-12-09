import glob, os, sys, re
from fontTools import subset
root = r'E:/人篸修煉'
srcs = glob.glob(root + '/ios/**/*.swift', recursive=True) + glob.glob(root + '/.uiux/*.md') + [root + '/.vibe/產品定稿.md', root + '/.vibe/PRD.md', root + '/README.md']
chars = set()
for f in srcs:
    try:
        t = open(f, encoding='utf-8').read()
    except Exception as e:
        print('skip', f, e); continue
    chars.update(ch for ch in t if ord(ch) > 0x2E7F)
extra = sys.argv[2] if len(sys.argv) > 2 else ''
chars.update(extra)
chars.update(chr(c) for c in range(0x20, 0x7F))
chars.update('，。、：；！？「」『』（）《》〈〉…—–·・％＋－×÷～')
text = ''.join(sorted(chars))
print('glyph chars', len(text))
opts = subset.Options(); opts.flavor = 'woff2'; opts.layout_features = ['*']; opts.name_IDs = ['*']; opts.notdef_outline = True
font = subset.load_font(root + '/ios/Rencan/Resources/Fonts/LXGWWenKaiTC-Regular.ttf', opts)
sub = subset.Subsetter(opts); sub.populate(text=text); sub.subset(font)
out = sys.argv[1]
subset.save_font(font, out, opts)
print(out, os.path.getsize(out))
