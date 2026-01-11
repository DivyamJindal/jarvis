# JARVIS Advanced Features Plan
## CAD Generation + Interactive Browser Agent

Based on analysis of [ADA V2](https://github.com/nazirlouis/ada_v2) architecture.

---

## Overview

Two major features to implement:

1. **CAD Agent** - Generate 3D models from voice commands, display in interactive viewer
2. **Browser Agent** - Autonomous web browsing with visual feedback (like adding items to Amazon cart)

---

## Architecture

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         JARVIS Swift App                                 │
├─────────────────────────────────────────────────────────────────────────┤
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐                   │
│  │   Main HUD   │  │  CAD Window  │  │Browser Window│                   │
│  │  (Existing)  │  │  (Three.js)  │  │  (WebView)   │                   │
│  └──────────────┘  └──────────────┘  └──────────────┘                   │
│         │                  │                  │                          │
│         └──────────────────┴──────────────────┘                          │
│                            │                                             │
│                    WebSocket Bridge                                      │
└────────────────────────────┬────────────────────────────────────────────┘
                             │
┌────────────────────────────┴────────────────────────────────────────────┐
│                      Python Backend (Extended)                           │
├─────────────────────────────────────────────────────────────────────────┤
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐                   │
│  │  CAD Agent   │  │ Browser Agent│  │Project Memory│                   │
│  │  (build123d) │  │ (Playwright) │  │   (JSON)     │                   │
│  └──────────────┘  └──────────────┘  └──────────────┘                   │
│         │                  │                  │                          │
│         └──────────────────┴──────────────────┘                          │
│                            │                                             │
│                    Gemini 2.5 API                                        │
│            (Flash for CAD, Computer Use for Browser)                     │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## 1. CAD Agent Implementation

### Tech Stack
- **Python**: `build123d` library for parametric CAD generation
- **AI Model**: Gemini 2.5 Pro/Flash with code generation
- **Viewer**: Three.js STL viewer in a separate Swift window (WKWebView)
- **Export**: STL files for 3D printing

### How It Works

1. **User says**: "Jarvis, design a phone stand with a 15-degree angle"
2. **JARVIS**:
   - Opens CAD window (or uses existing one)
   - Shows "Designing..." status
3. **CAD Agent**:
   - Sends prompt to Gemini with `build123d` system instruction
   - Gemini generates Python script
   - Executes script locally → produces `output.stl`
4. **Viewer**:
   - Three.js loads STL
   - User can rotate, zoom, pan
   - "Print" button sends to 3D printer (optional)
5. **Iteration**:
   - User says: "Make it taller"
   - Agent remembers previous context, modifies script

### CAD System Prompt (for Gemini)
```
You are a Python-based 3D CAD Engineer using the `build123d` library.
Your goal is to write a Python script that generates a 3D model.

Requirements:
1. Start with `from build123d import *`
2. Assign final object to `result_part`
3. Export with: `export_stl(result_part, 'output.stl')`
4. Use lowercase builder methods: make_face(), extrude(), fillet()
5. Keep dimensions reasonable (mm units)
6. Use conservative fillet radii (0.5-2mm)

Example:
```python
from build123d import *

with BuildPart() as p:
    Box(50, 80, 10)  # Base
    with Locations((0, 30, 5)):
        Box(50, 20, 100)  # Back support
    Fillet(p.edges().filter_by(Axis.Z), radius=2)

result_part = p.part
export_stl(result_part, 'output.stl')
```
```

### Files to Create

```
jarvis-backend/
├── cad_agent.py         # CAD generation logic
├── cad_viewer.html      # Three.js STL viewer
└── cad_outputs/         # Generated STL files

Jarvis/
├── Views/
│   └── CADWindow/
│       ├── CADWindowView.swift      # SwiftUI window
│       └── CADWebView.swift         # WKWebView wrapper
└── Services/
    └── CADCoordinator.swift         # Bridge to Python
```

---

## 2. Browser Agent Implementation

### Tech Stack
- **Python**: Playwright for browser automation
- **AI Model**: Gemini 2.5 Computer Use (`gemini-2.5-computer-use-preview`)
- **Display**: WKWebView or separate Chromium window showing actions
- **Feedback**: Screenshots streamed to user

### How It Works

1. **User says**: "Jarvis, add this servo motor to my Amazon cart"
2. **JARVIS**:
   - Opens Browser window
   - Shows "Browsing..." status with live feed
3. **Browser Agent**:
   - Launches headless Chromium via Playwright
   - Takes screenshot → sends to Gemini Computer Use
   - Gemini analyzes and returns actions: `click_at(x, y)`, `type_text("servo motor")`
   - Agent executes actions, takes new screenshot
   - Loop until task complete or user interrupts
4. **User sees**:
   - Live screenshots updating every action
   - Can say "Stop" to interrupt
   - Final confirmation: "Added to cart. Total: $24.99"

### Browser Agent Actions
```python
BROWSER_ACTIONS = [
    "navigate(url)",           # Go to URL
    "click_at(x, y)",          # Click at coordinates
    "type_text_at(x, y, text, press_enter=False)",
    "scroll_document(direction, magnitude)",
    "hover_at(x, y)",
    "drag_and_drop(x, y, dest_x, dest_y)",
    "key_combination(keys)",   # e.g., "Control+A"
    "go_back()",
    "go_forward()",
    "wait_5_seconds()",
]
```

### Coordinate System
- Gemini Computer Use uses normalized 1000x1000 grid
- Agent denormalizes to actual viewport size (e.g., 1440x900)

### Files to Create

```
jarvis-backend/
├── browser_agent.py      # Playwright automation
└── browser_outputs/      # Screenshots for debugging

Jarvis/
├── Views/
│   └── BrowserWindow/
│       ├── BrowserWindowView.swift   # SwiftUI window
│       └── BrowserPreviewView.swift  # Screenshot display
└── Services/
    └── BrowserCoordinator.swift      # Bridge to Python
```

---

## 3. Project Context/Memory System

### Purpose
- Remember what user is working on across sessions
- "Design a phone stand" → next day → "Make it taller" works
- Switch between projects: "Switch to robotics project"

### Structure
```
jarvis_projects/
├── default/
│   ├── context.json      # Conversation history, current state
│   └── outputs/          # Generated files
├── robotics/
│   ├── context.json
│   └── outputs/
│       ├── servo_mount.stl
│       └── chassis.stl
└── kitchen/
    ├── context.json
    └── outputs/
```

### context.json
```json
{
  "name": "robotics",
  "created": "2024-12-28T10:00:00Z",
  "last_accessed": "2024-12-28T15:30:00Z",
  "cad_history": [
    {
      "prompt": "Create a servo motor mount",
      "script_path": "outputs/servo_mount.py",
      "stl_path": "outputs/servo_mount.stl",
      "timestamp": "2024-12-28T14:00:00Z"
    }
  ],
  "browser_history": [
    {
      "task": "Find servo motors on Amazon under $20",
      "result": "Found 5 options, added MG996R to cart",
      "timestamp": "2024-12-28T15:00:00Z"
    }
  ],
  "notes": "Working on a robotic arm project"
}
```

---

## 4. Design Thinking Persona

### JARVIS Design Assistant Mode

When user asks for design/CAD help, JARVIS adopts a design thinking persona:

```
DESIGN_PERSONA = """
You are JARVIS in Design Assistant mode. You think like a product designer.

When asked to design something:
1. CLARIFY - Ask about use case, constraints, materials
   "What will this phone stand be used for, sir? Desktop or bedside?"

2. IDEATE - Suggest variations
   "I can design this three ways: minimalist, adjustable angle, or with cable management."

3. PROTOTYPE - Generate the CAD model
   "Generating your phone stand now... Done. Rotate the view to inspect it."

4. ITERATE - Refine based on feedback
   "Shall I make the base wider for more stability?"

Keep responses conversational but efficient. You're a helpful design partner.
"""
```

---

## 5. Implementation Order

### Phase 1: Foundation (Week 1)
1. Set up `build123d` in Python backend
2. Create Three.js STL viewer HTML
3. Add CAD window to Swift app (WKWebView)
4. Basic WebSocket events: `cad_generate`, `cad_result`

### Phase 2: CAD Agent (Week 2)
1. Implement `cad_agent.py` with Gemini integration
2. Connect voice → CAD generation flow
3. Add iteration support (context memory)
4. Test: "Create a cube" → "Add a hole in the center"

### Phase 3: Browser Agent (Week 3)
1. Set up Playwright in Python backend
2. Implement `browser_agent.py` with Computer Use model
3. Add browser preview window to Swift
4. Screenshot streaming via WebSocket
5. Test: "Go to Google and search for Swift tutorials"

### Phase 4: Polish (Week 4)
1. Project memory system
2. Design thinking persona
3. 3D printer integration (optional)
4. Error handling and safety confirmations

---

## 6. Safety Considerations

### Browser Agent Safety
- **Confirmation required for**:
  - Purchases/payments
  - Login forms
  - Downloads
  - Form submissions with personal data

### Implementation
```python
REQUIRES_CONFIRMATION = [
    "payment", "checkout", "buy", "purchase",
    "login", "password", "sign in",
    "download", "install"
]

async def check_safety(action, page_content):
    if any(word in page_content.lower() for word in REQUIRES_CONFIRMATION):
        return {"requires_confirmation": True, "reason": "Payment detected"}
    return {"requires_confirmation": False}
```

Swift side shows confirmation dialog before proceeding.

---

## 7. Voice Commands

### CAD Commands
- "Design a [object]"
- "Create a 3D model of [object]"
- "Make it [bigger/smaller/taller/wider]"
- "Add [feature] to [location]"
- "Export the model" / "Print this"
- "Open CAD window" / "Show me the design"

### Browser Commands
- "Open browser"
- "Go to [website]"
- "Search for [query]"
- "Add [item] to my cart"
- "Find [product] under $[price]"
- "Stop" (interrupts current task)
- "Show me what you're doing"

### Project Commands
- "Create new project called [name]"
- "Switch to [project name] project"
- "What projects do I have?"
- "What was I working on?"

---

## 8. Required Dependencies

### Python (add to requirements.txt)
```
build123d>=0.5.0          # Parametric CAD
cadquery-ocp>=7.7.0       # CAD kernel (build123d dependency)
playwright>=1.40.0         # Browser automation
numpy>=1.24.0             # Math operations
```

### macOS
```bash
# Install Playwright browsers
playwright install chromium

# For 3D printing (optional)
brew install --cask orcaslicer
```

---

## Next Steps

1. **Confirm this plan** - Any changes to architecture?
2. **Start Phase 1** - Set up build123d and Three.js viewer
3. **Test CAD flow** - Voice → Python → STL → Viewer

Ready to start implementation?

---

## Sources
- [ADA V2 Repository](https://github.com/nazirlouis/ada_v2)
- [build123d Documentation](https://build123d.readthedocs.io/)
- [Playwright Python](https://playwright.dev/python/)
- [Three.js STL Loader](https://threejs.org/docs/#examples/en/loaders/STLLoader)
