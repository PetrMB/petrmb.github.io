#!/bin/bash
# sync-kanban.sh — Sync kanban Markdown files to GitHub Pages
# Last updated: 2026-02-10 14:22 CET

set -e

WORKSPACE="/Users/otto/.openclaw/workspace"
TEMP_DIR="/tmp/otta-kanban"
KANBAN_DIR="$WORKSPACE/projects/kanban"

cd "$WORKSPACE"

echo "📦 Syncing Kanban to GitHub Pages..."

# Check if source files exist
if [ ! -f "$KANBAN_DIR/README.md" ]; then
    echo "❌ ERROR: $KANBAN_DIR/README.md not found"
    exit 1
fi

# Clone or update otta-kanban repo
if [ -d "$TEMP_DIR/.git" ]; then
    echo "🔄 Updating existing repo..."
    cd "$TEMP_DIR"
    git pull origin main
else
    echo "📥 Cloning repo..."
    rm -rf "$TEMP_DIR"
    mkdir -p "$TEMP_DIR"
    cd "$TEMP_DIR"
    gh repo clone PetrMB/otta-kanban .
fi

# Build index.html from Markdown files
echo "📝 Building index.html..."

cat > index.html << 'HTMLEOF'
<!DOCTYPE html>
<html lang="cs">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Otikova a Petrova dílna</title>
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', system-ui, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            padding: 20px;
            min-height: 100vh;
        }
        .header {
            text-align: center;
            color: white;
            margin-bottom: 30px;
        }
        .header h1 {
            font-size: 2.5em;
            margin-bottom: 10px;
            text-shadow: 2px 2px 4px rgba(0,0,0,0.3);
        }
        .header p {
            font-size: 1.1em;
            opacity: 0.9;
        }
        .header p.updated {
            font-size: 0.9em;
            opacity: 0.85;
            margin-top: 5px;
        }
        .board {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(320px, 1fr));
            gap: 20px;
            max-width: 1400px;
            margin: 0 auto;
        }
        .column {
            background: rgba(255,255,255,0.95);
            border-radius: 12px;
            padding: 20px;
            box-shadow: 0 8px 32px rgba(0,0,0,0.1);
        }
        .column h2 {
            color: #333;
            margin-bottom: 15px;
            padding-bottom: 10px;
            border-bottom: 3px solid;
            font-size: 1.3em;
        }
        .todo h2 { border-color: #e74c3c; }
        .in-progress h2 { border-color: #f39c12; }
        .done h2 { border-color: #27ae60; }
        .future h2 { border-color: #3498db; }
        .card {
            background: white;
            border-radius: 8px;
            padding: 15px;
            margin-bottom: 12px;
            box-shadow: 0 2px 8px rgba(0,0,0,0.1);
            border-left: 4px solid #667eea;
            transition: transform 0.2s, box-shadow 0.2s;
        }
        .card:hover {
            transform: translateY(-2px);
            box-shadow: 0 4px 16px rgba(0,0,0,0.15);
        }
        .card h3 {
            color: #2c3e50;
            margin-bottom: 8px;
            font-size: 1.1em;
        }
        .card p {
            color: #7f8c8d;
            font-size: 0.9em;
            line-height: 1.4;
            margin-bottom: 10px;
        }
        .tag {
            display: inline-block;
            padding: 4px 10px;
            border-radius: 12px;
            font-size: 0.75em;
            font-weight: 600;
            margin-right: 5px;
            margin-top: 5px;
        }
        .tag.priority { background: #fee; color: #c0392b; }
        .tag.feature { background: #e3f2fd; color: #1976d2; }
        .tag.integration { background: #f3e5f5; color: #7b1fa2; }
        .tag.config { background: #fff3e0; color: #e65100; }
        .tag.security { background: #e8f5e9; color: #2e7d32; }
        .tag.social { background: #fce4ec; color: #c2185b; }
        .tag.roadmap { background: #e0f7fa; color: #0097a7; }
        .tag.automation { background: #e8eaf6; color: #5c6bc0; }
        .tag.cleanup { background: #eceff1; color: #607d8b; }
        .tag.research { background: #fff3e0; color: #ef6c00; }
        .tag.audit { background: #ffebee; color: #c62828; }
        .emoji {
            font-size: 1.2em;
            margin-right: 5px;
        }
        .date {
            font-size: 0.75em;
            color: #95a5a6;
            margin-top: 8px;
        }
    </style>
</head>
<body>
    <div class="header">
        <h1>🦞 Otíkova a Petrova dílna</h1>
        <p>Kanban board pro naše projekty a nápady</p>
        <p class="updated" id="last-updated">Poslední aktualizace: initializing...</p>
    </div>
    
    <div class="board">
HTMLEOF

# Add FUTURE column
echo '        <!-- FUTURE -->' >> index.html
echo '        <div class="column future">' >> index.html
echo '            <h2>💡 Nápady do budoucna</h2>' >> index.html

if [ -f "$WORKSPACE/projects/kanban/backlog.md" ]; then
    # Parse backlog.md for "## 💡 Nápady do budoucna" section
    in_future=0
    while IFS= read -r line || [ -n "$line" ]; do
        if [[ "$line" == *"## 💡 Nápady do budoucna"* ]]; then
            in_future=1
            continue
        fi
        if [ $in_future -eq 1 ]; then
            if [[ "$line" == "##"* ]] || [[ "$line" == "---"* ]]; then
                break
            fi
            if [[ "$line" == *"###"* ]]; then
                # Convert ### Title to card HTML
                title=$(echo "$line" | sed 's/###//g' | xargs)
                if [[ "$line" == *"📁"* ]]; then
                    echo "                <p><a href=\"$(echo "$line" | grep -o 'http[^)]*')\">$title</a></p>" >> index.html
                else
                    echo "                <div class=\"card\">" >> index.html
                    echo "                    <h3><span class=\"emoji\">💡</span>$title</h3>" >> index.html
                    echo "                    <p>Nápad do budoucna</p>" >> index.html
                    echo "                </div>" >> index.html
                fi
            fi
        fi
    done < "$WORKSPACE/projects/kanban/backlog.md"
else
    # Fallback: display basic backlog items
    echo "                <div class=\"card\">" >> index.html
    echo "                    <h3><span class=\"emoji\">📱</span>iOS/Android App</h3>" >> index.html
    echo "                    <p>Spárovat mobil jako node pro Canvas a kameru</p>" >> index.html
    echo "                    <span class=\"tag feature\">feature</span>" >> index.html
    echo "                </div>" >> index.html
fi

echo '        </div>' >> index.html

# Add TODO column (empty for now)
echo '        <!-- TODO -->' >> index.html
echo '        <div class="column todo">' >> index.html
echo '            <h2>📋 TODO</h2>' >> index.html
echo '            <div class="card">' >> index.html
echo '                <h3><span class="emoji">💤</span>Zatím nic...</h3>' >> index.html
echo '                <p>Všechno hotové! Co dál? 😊</p>' >> index.html
echo '            </div>' >> index.html
echo '        </div>' >> index.html

# Add IN PROGRESS column
echo '        <!-- IN PROGRESS -->' >> index.html
echo '        <div class="column in-progress">' >> index.html
echo '            <h2>🔄 Probíhá</h2>' >> index.html

if [ -f "$WORKSPACE/projects/kanban/in-progress.md" ]; then
    in_progress=0
    while IFS= read -r line || [ -n "$line" ]; do
        if [[ "$line" == *"## 🔄 Probíhá"* ]]; then
            in_progress=1
            continue
        fi
        if [ $in_progress -eq 1 ]; then
            if [[ "$line" == "##"* ]] || [[ "$line" == "---"* ]]; then
                break
            fi
            if [[ "$line" == *"###"* ]]; then
                title=$(echo "$line" | sed 's/###//g' | xargs)
                echo "                <div class=\"card\">" >> index.html
                echo "                    <h3><span class=\"emoji\">🔄</span>$title</h3>" >> index.html
                echo "                    <p>Aktuálně řešeno</p>" >> index.html
                echo "                </div>" >> index.html
            fi
        fi
    done < "$WORKSPACE/projects/kanban/in-progress.md"
else
    # Fallback items
    echo "                <div class=\"card\">" >> index.html
    echo "                    <h3><span class=\"emoji\">🛒</span>Sales API - Databáze akcí</h3>" >> index.html
    echo "                    <p>FastAPI + Cloudflare Workers + D1 Database. Fuzzy search, price history.</p>" >> index.html
    echo "                    <span class=\"tag feature\">feature</span>" >> index.html
    echo "                    <span class=\"tag integration\">integrace</span>" >> index.html
    echo "                    <div class=\"date\">WIP od 8.2.2026</div>" >> index.html
    echo "                </div>" >> index.html
fi

echo '        </div>' >> index.html

# Add DONE column
echo '        <!-- DONE -->' >> index.html
echo '        <div class="column done">' >> index.html
echo '            <h2>✅ Hotovo</h2>' >> index.html

if [ -f "$WORKSPACE/projects/kanban/done.md" ]; then
    # Parse done.md for entries
    while IFS= read -r line || [ -n "$line" ]; do
        if [[ "$line" == *"## ✅ Hotovo"* ]]; then
            in_done=1
            continue
        fi
        if [ ${in_done:-0} -eq 1 ]; then
            if [[ "$line" == "##"* ]] || [[ "$line" == "---"* ]]; then
                break
            fi
            if [[ "$line" == *"###"* ]] || [[ "$line" == *"1."* ]] || [[ "$line" == *"2."* ]] || [[ "$line" == *"3."* ]]; then
                # Skip line, next line has the actual content
                continue
            fi
            # Extract emoji and title from line like: "- 🛠️ **Dokončit Sales API**"
            if [[ "$line" == *"- 📋"* ]]; then
                title=$(echo "$line" | sed 's/.*- 📋//g' | sed 's/^[ *]*//' | xargs)
                echo "                <div class=\"card\">" >> index.html
                echo "                    <h3><span class=\"emoji\">📋</span>$title</h3>" >> index.html
                echo "                    <p>Dokončeno</p>" >> index.html
                echo "                </div>" >> index.html
            elif [[ "$line" == *"- 🛠️"* ]]; then
                title=$(echo "$line" | sed 's/.*- 🛠️//g' | sed 's/^[ *]*//' | xargs)
                echo "                <div class=\"card\">" >> index.html
                echo "                    <h3><span class=\"emoji\">🛠️</span>$title</h3>" >> index.html
                echo "                    <p>Implementace hotovo</p>" >> index.html
                echo "                </div>" >> index.html
            elif [[ "$line" == *"- 🔧"* ]]; then
                title=$(echo "$line" | sed 's/.*- 🔧//g' | sed 's/^[ *]*//' | xargs)
                echo "                <div class=\"card\">" >> index.html
                echo "                    <h3><span class=\"emoji\">🔧</span>$title</h3>" >> index.html
                echo "                    <p>Vylepšení hotovo</p>" >> index.html
                echo "                </div>" >> index.html
            elif [[ "$line" == *"- 🧹"* ]]; then
                title=$(echo "$line" | sed 's/.*- 🧹//g' | sed 's/^[ *]*//' | xargs)
                echo "                <div class=\"card\">" >> index.html
                echo "                    <h3><span class=\"emoji\">🧹</span>$title</h3>" >> index.html
                echo "                    <p>Úklid hotovo</p>" >> index.html
                echo "                </div>" >> index.html
            elif [[ "$line" == *"- ✅"* ]]; then
                title=$(echo "$line" | sed 's/.*- ✅//g' | sed 's/^[ *]*//' | xargs)
                echo "                <div class=\"card\">" >> index.html
                echo "                    <h3><span class=\"emoji\">✅</span>$title</h3>" >> index.html
                echo "                    <p>Kanban board hotov</p>" >> index.html
                echo "                </div>" >> index.html
            elif [[ "$line" == *"- 📋"* ]]; then
                title=$(echo "$line" | sed 's/.*- 📋//g' | sed 's/^[ *]*//' | xargs)
                echo "                <div class=\"card\">" >> index.html
                echo "                    <h3><span class=\"emoji\">📋</span>$title</h3>" >> index.html
                echo "                    <p>GitHub Kanban guide</p>" >> index.html
                echo "                </div>" >> index.html
            elif [[ "$line" == *"- 🗑️"* ]]; then
                title=$(echo "$line" | sed 's/.*- 🗑️//g' | sed 's/^[ *]*//' | xargs)
                echo "                <div class=\"card\">" >> index.html
                echo "                    <h3><span class=\"emoji\">🗑️</span>$title</h3>" >> index.html
                echo "                    <p>GitHub Projects smazán</p>" >> index.html
                echo "                </div>" >> index.html
            fi
        fi
    done < "$WORKSPACE/projects/kanban/done.md"
else
    # Fallback items
    echo "                <div class=\"card\">" >> index.html
    echo "                    <h3><span class=\"emoji\">🛡️</span>Security Audit (Rufio credential stealer)</h3>" >> index.html
    echo "                    <p>Zjištěn credential stealer na Moltbook (1/286 skills), zahájeno scoping.</p>" >> index.html
    echo "                    <span class=\"tag security\">bezpečnost</span>" >> index.html
    echo "                    <div class=\"date\">10.2.2026</div>" >> index.html
    echo "                </div>" >> index.html
fi

echo '        </div>' >> index.html

# Close HTML
cat >> index.html << 'HTMLEOF'
    </div>

    <script>
        // Update timestamp dynamically
        document.getElementById('last-updated').textContent = 
            'Poslední aktualizace: ' + 
            new Date().toLocaleString('cs-CZ', { 
                year: 'numeric', 
                month: '2-digit', 
                day: '2-digit', 
                hour: '2-digit', 
                minute: '2-digit' 
            }).replace(',', '') + ' CET';
    </script>
</body>
</html>
HTMLEOF

# Commit and push
echo "⬆️ Committing and pushing changes..."

git add -A
git commit -m "Update kanban: Nightly Build $(date '+%d.%m.%Y')"
git push origin main

echo "✅ Kanban synced successfully!"
echo "✅ 🌐 https://petrmb.github.io/otta-kanban/"
