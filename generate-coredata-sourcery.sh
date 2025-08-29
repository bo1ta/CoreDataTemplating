#!/bin/bash

# generate-coredata-sourcery.sh - Sourcery + Core Data model generation

set -e

# Configuration
PROJECT_ROOT="$(pwd)"
MODELS_DIR="$PROJECT_ROOT/WorkoutM8/Models"
TEMPLATES_DIR="$PROJECT_ROOT/Templates"
GENERATED_DIR="$PROJECT_ROOT/WorkoutM8/Generated"
XCDATAMODEL_PATH="$PROJECT_ROOT/WorkoutM8/CoreData/WorkoutDB.xcdatamodeld/WorkoutDB.xcdatamodel"
PYTHON_UPDATER="$PROJECT_ROOT/Scripts/update_coredata_model.py"

echo "🏗️  Sourcery + Core Data Generation Pipeline"
echo "============================================="

echo "📋 Validating environment..."

if ! command -v sourcery &> /dev/null; then
    echo "❌ Sourcery not found. Install with: brew install sourcery"
    exit 1
fi

if ! command -v python3 &> /dev/null; then
    echo "❌ Python 3 not found"
    exit 1
fi

if [ ! -d "$MODELS_DIR" ]; then
    echo "❌ Models directory not found: $MODELS_DIR"
    exit 1
fi

if [ ! -d "$TEMPLATES_DIR" ]; then
    echo "❌ Templates directory not found: $TEMPLATES_DIR"
    exit 1
fi

echo "✅ Environment validated"

echo "🧹 Cleaning previous generated files..."
rm -rf "$GENERATED_DIR"
mkdir -p "$GENERATED_DIR"

echo "⚡ Running Sourcery..."
sourcery \
    --sources "$MODELS_DIR" \
    --templates "$TEMPLATES_DIR" \
    --output "$GENERATED_DIR" \
    --verbose

if [ $? -eq 0 ]; then
    echo "✅ Sourcery generation completed"
else
    echo "❌ Sourcery generation failed"
    exit 1
fi

echo "📝 Updating Core Data model..."

if [ -f "$PYTHON_UPDATER" ]; then
    echo "✅ Python updater found: $PYTHON_UPDATER"
    echo "🔍 Running: python3 \"$PYTHON_UPDATER\" --source \"$MODELS_DIR\" --model \"$XCDATAMODEL_PATH\" --verbose"

    # Capture both stdout and stderr
    python3 "$PYTHON_UPDATER" \
        --source "$MODELS_DIR" \
        --model "$XCDATAMODEL_PATH" \
        --verbose 2>&1 | tee /tmp/python_updater.log

    PYTHON_EXIT_CODE=${PIPESTATUS[0]}

    if [ $PYTHON_EXIT_CODE -eq 0 ]; then
        echo "✅ Core Data model updated"
        echo "📋 Python script output:"
        cat /tmp/python_updater.log
    else
        echo "❌ Core Data model update failed with exit code: $PYTHON_EXIT_CODE"
        echo "📋 Python script output:"
        cat /tmp/python_updater.log
        exit 1
    fi
else
    echo "❌ Core Data updater not found: $PYTHON_UPDATER"
    echo "   Current directory: $(pwd)"
    echo "   Looking for: $PYTHON_UPDATER"
    echo "   Available files in Scripts/:"
    ls -la "$PROJECT_ROOT/Scripts/" 2>/dev/null || echo "   Scripts/ directory doesn't exist"
    exit 1
fi

echo "🔍 Validating generated Swift code..."

VALIDATION_ERRORS=0
for swift_file in "$GENERATED_DIR"/**/*.swift; do
    if [ -f "$swift_file" ]; then
        if ! xcrun -sdk macosx swiftc -parse "$swift_file" > /dev/null 2>&1; then
            echo "❌ Syntax error in: $(basename "$swift_file")"
            VALIDATION_ERRORS=$((VALIDATION_ERRORS + 1))
        fi
    fi
done

if [ $VALIDATION_ERRORS -eq 0 ]; then
    echo "✅ All generated Swift files have valid syntax"
else
    echo "❌ Found $VALIDATION_ERRORS files with syntax errors"
fi

echo ""
echo "📊 Generation Summary"
echo "===================="

# Count generated files
ENTITY_FILES=$(find "$GENERATED_DIR" -name "*Entity.swift" | wc -l | tr -d ' ')

echo "📄 Generated files:"
echo "   • $ENTITY_FILES Core Data entity classes"

# List generated entities
echo ""
echo "🏛️  Generated Entities:"
for file in "$GENERATED_DIR"/**/*Entity.swift; do
    if [ -f "$file" ]; then
        entity_name=$(basename "$file" ".swift")
        model_name=$(echo "$entity_name" | sed 's/Entity$//')
        echo "   • $model_name → $entity_name"
    fi
done

echo ""
echo "📂 Generated File Structure:"
find "$GENERATED_DIR" -name "*.swift" | sed 's|^'"$GENERATED_DIR"'/||' | sort | sed 's/^/   /'

echo ""
echo "🎯 Next Steps"
echo "============="
echo "1. 🔧 Verify Core Data model in Xcode:"
echo "   • Open $XCDATAMODEL_PATH"
echo "   • Verify entities match your struct definitions"
echo "   • Set Codegen to 'Manual/None' for each entity"
echo ""
echo "2. 🏗️  Build your project to verify everything works"
echo ""
echo "3. 🔄 To regenerate after model changes:"
echo "   ./$(basename "$0")"

echo ""
echo "🎉 Generation completed successfully!"

exit 0
