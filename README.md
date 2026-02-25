🍬 Number Rush ⭐
A candy-themed cluster match game built with Godot 4, blending the addictive mechanics of match-3 puzzlers with a number fusion twist — think Candy Crush meets 2048, wrapped in a vibrant Sugar Rush aesthetic.


🎮 How to Play

Tap a tile to select it, then tap an adjacent tile to swap — or simply drag from one tile to the next
Create clusters of 3 or more connected tiles with the same number
Matched tiles fuse into one — their values are summed into the bottom-right tile of the cluster
New tiles fall from above, potentially creating chain reactions (tumbles)
Each consecutive tumble increases your multiplier: x1 → x2 → x3 → ...
Score as high as you can — there are no move limits, only your skill!



🎨 Visual Design

Rounded tiles built with Polygon2D — no boring squares
Golden ratio colour system: every distinct number gets a mathematically unique colour using the golden angle (value × 0.618... mod 1.0) in HSV space — guaranteed no two values share the same colour
Bold outlined numbers rendered with 8-pass shadow layering for a thick, rounded graffiti-style look
Vivid candy aesthetic: hot pink and purple header, diagonal candy stripe background, gloss shine on every tile, accent stripe and corner sparkle dots
Sparkle VFX (✨💫🌟) that float up when tiles are matched
Screen flash effect when Frenzy Mode activates


📋 Scoring
ActionPointsCluster of 33² × 5 = 45 ptsCluster of 44² × 5 = 80 ptsCluster of 55² × 5 = 125 ptsCluster of NN² × 5 ptsTumble x2score × 2Tumble x3score × 3Frenzy Modescore × 8
Larger clusters are exponentially more valuable — always aim big!

🖥️ Screens
Main Menu

Vibrant Sugar Rush title with bold outlined font
Last 5 results displayed with score, best cluster size, and timestamp
Play button to jump straight in

Game

7×7 grid of numbered candy tiles
Live SCORE, TUMBLE multiplier, and BEST tile panels
In-game messages for combos, mega clusters, and Frenzy activation
Menu button to return and save your result


🚀 Getting Started
Requirements

Godot Engine 4.2+

Run Locally
bashgit clone https://github.com/yourusername/sugar-rush-number-fusion.git
```

1. Open **Godot 4**
2. Click **Import** and select the `project.godot` file
3. Press **F5** (or the ▶️ Play button) to run

---

## 📁 Project Structure
```
sugar-rush-match3/
├── project.godot              # Godot project configuration
├── scenes/
│   ├── Menu.tscn              # Main menu scene
│   └── Game.tscn              # Game scene
├── scripts/
│   ├── Global.gd              # Autoload — persists score history between scenes
│   ├── Menu.gd                # Menu UI and results display
│   └── Game.gd                # All game logic (grid, clusters, frenzy, VFX)
└── README.md

🔧 Key Technical Details
Colour System
Uses the golden ratio (φ ≈ 0.618) to map any integer value to a unique hue in HSV colour space:
gdscriptvar hue = fmod(float(value) * 0.618033988749895, 1.0)
var color = Color.from_hsv(hue, saturation, brightness)
This guarantees perceptually distinct colours for every possible tile value, with no palette collisions.
Cluster Detection
BFS flood-fill scans the grid for connected groups of same-value tiles. Any group of 3 or more scores and merges.
Rounded Tiles
All tile shapes are built procedurally with Polygon2D using a _rounded_rect_poly() helper that approximates rounded corners with 8 arc segments per corner.
Frenzy Stars
Star tiles (⭐) spawn rarely via weighted random. Forming a cluster containing star tiles increments the frenzy counter. At 3 stars, Frenzy Mode begins.

📝 License
MIT — fork it, mod it, ship it!

Built with ❤️ and 🍬 in Godot 4 

👨‍💻 Author
Luis Moura
Computer Engineering Student
