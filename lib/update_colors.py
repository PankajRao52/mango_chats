import os
import re

color_map = {
    r'Colors\.white(?![0-9])': 'Color(0xFFFFFFFF)',
    r'Colors\.grey\[400\]': 'Color(0xFF94A3B8)',
    r'Colors\.grey\[500\]': 'Color(0xFF94A3B8)',
    r'Colors\.grey': 'Color(0xFF94A3B8)',
    r'Color\(0xFFFFFFFF\)70': 'Color(0xFFFFFFFF).withValues(alpha: 0.7)' # in case Colors.white70 was somehow affected if I was wrong, but negative lookahead is there
}

base_dir = '/Users/pankaj/mango_chats/lib'
for root, dirs, files in os.walk(base_dir):
    for f in files:
        if f.endswith('.dart'):
            path = os.path.join(root, f)
            with open(path, 'r') as file:
                content = file.read()
            
            new_content = content
            for old, new in color_map.items():
                new_content = re.sub(old, new, new_content)

            if new_content != content:
                with open(path, 'w') as file:
                    file.write(new_content)
                print(f'Updated {path}')
