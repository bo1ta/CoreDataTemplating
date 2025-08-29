#!/usr/bin/env python3
"""
Core Data Model Updater
Automatically updates .xcdatamodeld files based on DTO annotations
"""

import os
import re
import xml.etree.ElementTree as ET
from typing import Dict, List, Optional, Tuple
import argparse

class CoreDataAttribute:
    def __init__(self, name: str, attr_type: str, optional: bool = True, primary_key: bool = False):
        self.name = name
        self.attr_type = attr_type
        self.optional = optional
        self.primary_key = primary_key
        self.indexed = False
        self.unique = False

    def __repr__(self):
        return f"Attribute({self.name}: {self.attr_type}{'?' if self.optional else ''}{' PK' if self.primary_key else ''})"

class CoreDataRelationship:
    def __init__(self, name: str, destination: str, to_many: bool = False, inverse: Optional[str] = None):
        self.name = name
        self.destination = destination
        self.to_many = to_many
        self.inverse = inverse

    def __repr__(self):
        return f"Relationship({self.name} → {self.destination}{'[]' if self.to_many else ''})"

class CoreDataEntity:
    def __init__(self, name: str, class_name: Optional[str] = None):
        self.name = name
        self.class_name = class_name or name
        self.attributes: List[CoreDataAttribute] = []
        self.relationships: List[CoreDataRelationship] = []

    def __repr__(self):
        return f"Entity({self.name}: {len(self.attributes)} attrs, {len(self.relationships)} rels)"

class DTOParser:
    """Parse Swift DTOs with Sourcery annotations to extract Core Data info"""

    def parse_swift_files(self, source_dir: str) -> List[CoreDataEntity]:
        entities = []

        for root, dirs, files in os.walk(source_dir):
            for file in files:
                if file.endswith('.swift'):
                    file_path = os.path.join(root, file)
                    try:
                        entity = self.parse_swift_file(file_path)
                        if entity:
                            entities.append(entity)
                            print(f"✅ Parsed {entity.name} from {file}")
                    except Exception as e:
                        print(f"❌ Error parsing {file_path}: {e}")

        return entities

    def parse_swift_file(self, file_path: str) -> Optional[CoreDataEntity]:
        with open(file_path, 'r', encoding='utf-8') as f:
            content = f.read()

        # Check if this is a CoreDataEntity using Sourcery annotation
        if 'sourcery:CoreDataEntity' not in content:
            return None

        # Extract struct name
        struct_match = re.search(r'(?:public\s+)?struct\s+(\w+)(?:\s*:\s*[^{]+)?\s*{', content)
        if not struct_match:
            return None

        struct_name = struct_match.group(1)

        # Extract entity name from annotation or use default
        entity_name_match = re.search(r'//\s*sourcery:EntityName\s*=\s*"([^"]+)"', content)
        if entity_name_match:
            entity_name = entity_name_match.group(1)
        else:
            entity_name = f"{struct_name}Entity"

        entity = CoreDataEntity(entity_name, entity_name)

        # Parse properties with annotations
        self.parse_properties(content, entity)
        self.parse_relationships(content, entity)

        return entity if entity.attributes or entity.relationships else None

    def parse_properties(self, content: str, entity: CoreDataEntity):
        """Parse properties with Sourcery annotations"""
        # Pattern to find properties with optional sourcery annotations above them
        property_pattern = r'(?:(?://\s*sourcery:[^\n]+\n)+)?\s*(?:public\s+)?(?:let|var)\s+(\w+)\s*:\s*([^=\n]+?)(?:\s*=\s*[^\n]+)?\s*(?://[^\n]*)?'

        for match in re.finditer(property_pattern, content):
            prop_name = match.group(1)
            prop_type = match.group(2).strip()

            # Look for annotations before this property
            lines = content[:match.start()].split('\n')
            annotations = self.extract_annotations(lines)

            # Skip if this is a relationship
            if 'Relationship' in annotations:
                continue

            # Determine if it's optional
            is_optional = '?' in prop_type
            prop_type = prop_type.replace('?', '').strip()

            # Convert Swift type to Core Data type
            core_data_type = self.swift_to_core_data_type(prop_type)

            # Check if it's a primary key
            is_primary_key = annotations.get('AttributePrimaryKey') == "true"

            # Create attribute
            attribute = CoreDataAttribute(prop_name, core_data_type, is_optional, is_primary_key)

            # Handle other annotations
            if 'AttributeIndexed' in annotations:
                attribute.indexed = True
            if 'AttributeUnique' in annotations:
                attribute.unique = True

            entity.attributes.append(attribute)

    def parse_relationships(self, content: str, entity: CoreDataEntity):
        """Parse relationship annotations"""
        # Look for relationship annotations
        relationship_pattern = r'//\s*sourcery:Relationship\s*=\s*"([^"]+)"'

        for match in re.finditer(relationship_pattern, content):
            # Extract relationship info from annotation
            rel_info = match.group(1)
            rel_parts = rel_info.split(',')
            rel_dict = {}

            for part in rel_parts:
                if '=' in part:
                    key, value = part.split('=', 1)
                    rel_dict[key.strip()] = value.strip().strip('"')

            if 'name' in rel_dict and 'entity' in rel_dict:
                to_many = rel_dict.get('toMany', 'false').lower() == 'true'
                inverse = rel_dict.get('inverse')

                relationship = CoreDataRelationship(
                    rel_dict['name'],
                    rel_dict['entity'],
                    to_many,
                    inverse
                )
                entity.relationships.append(relationship)

    def extract_annotations(self, lines: List[str]) -> Dict[str, str]:
        """Extract sourcery annotations from lines"""
        annotations = {}

        for line in reversed(lines):
            line = line.strip()
            if not line.startswith('// sourcery:'):
                break

            annotation_match = re.search(r'//\s*sourcery:(\w+)(?:\s*=\s*"([^"]*)")?', line)
            if annotation_match:
                key = annotation_match.group(1)
                value = annotation_match.group(2) if annotation_match.group(2) else "true"
                annotations[key] = value

        return annotations

    def swift_to_core_data_type(self, swift_type: str) -> str:
        type_mapping = {
            'String': 'String',
            'Int': 'Integer 32',
            'Int16': 'Integer 16',
            'Int32': 'Integer 32',
            'Int64': 'Integer 64',
            'Double': 'Double',
            'Float': 'Float',
            'Bool': 'Boolean',
            'Date': 'Date',
            'UUID': 'UUID',
            'Data': 'Binary Data',
            'URL': 'URI'
        }
        return type_mapping.get(swift_type, 'String')

class CoreDataModelUpdater:
    """Updates .xcdatamodeld XML files"""

    def __init__(self, model_path: str):
        self.model_path = model_path
        self.contents_path = os.path.join(model_path, 'contents')

    def find_contents_file(self) -> Optional[str]:
        """Find the actual contents file within the .xcdatamodeld package"""
        # Check if the provided path is the .xcdatamodeld directory
        if not os.path.isdir(self.model_path):
            print(f"❌ Model path is not a directory: {self.model_path}")
            return None

        # Look for .xcdatamodel directories inside the .xcdatamodeld
        for item in os.listdir(self.model_path):
            if item.endswith('.xcdatamodel'):
                xcdatamodel_dir = os.path.join(self.model_path, item)
                contents_path = os.path.join(xcdatamodel_dir, 'contents')

                if os.path.exists(contents_path):
                    print(f"✅ Found contents file: {contents_path}")
                    return contents_path
                else:
                    print(f"⚠️  Found .xcdatamodel but no contents file: {xcdatamodel_dir}")

        # If no .xcdatamodel found, check if there's a contents file directly
        contents_path = os.path.join(self.model_path, 'contents')
        if os.path.exists(contents_path):
            print(f"✅ Found contents file (old format): {contents_path}")
            return contents_path

        print(f"❌ Could not find contents file in {self.model_path}")
        print(f"📁 Directory contents: {os.listdir(self.model_path)}")
        return None

    def update_model(self, entities: List[CoreDataEntity]):
        """Update the Core Data model with new entities"""
        if not self.contents_path:
            print("❌ No contents file found, cannot update model")
            return False

        # Parse existing model or create new one
        if os.path.exists(self.contents_path):
            try:
                tree = ET.parse(self.contents_path)
                root = tree.getroot()
                print("✅ Successfully parsed existing model")
            except ET.ParseError as e:
                print(f"❌ Failed to parse existing model: {e}")
                print("🆕 Creating new model...")
                root = self.create_new_model()
                tree = ET.ElementTree(root)
        else:
            print("🆕 Creating new model (no existing contents file)")
            root = self.create_new_model()
            tree = ET.ElementTree(root)

        # Remove existing entities that we're regenerating
        entity_names = {entity.name for entity in entities}
        entities_removed = 0
        for existing_entity in root.findall('entity'):
            if existing_entity.get('name') in entity_names:
                root.remove(existing_entity)
                entities_removed += 1

        print(f"🗑️  Removed {entities_removed} existing entities")

        # Add updated entities
        entities_added = 0
        for entity in entities:
            entity_element = self.create_entity_element(entity)
            root.append(entity_element)
            entities_added += 1
            print(f"➕ Added entity: {entity.name}")

        # Format and save
        self.format_xml(root)
        try:
            # Create directory if it doesn't exist
            os.makedirs(os.path.dirname(self.contents_path), exist_ok=True)

            tree.write(self.contents_path, encoding='utf-8', xml_declaration=True)
            print(f"💾 Saved updated model to: {self.contents_path}")
            print(f"📊 Summary: {entities_removed} removed, {entities_added} added")
            return True
        except Exception as e:
            print(f"❌ Failed to write model: {e}")
            import traceback
            traceback.print_exc()
            return False

    def create_new_model(self) -> ET.Element:
        """Create a new Core Data model XML structure"""
        root = ET.Element('model')
        root.set('type', 'com.apple.IDECoreDataModeler.DataModel')
        root.set('documentVersion', '1.0')
        root.set('lastSavedToolsVersion', '21513')
        root.set('systemVersion', '22D68')
        root.set('minimumToolsVersion', 'Automatic')
        root.set('sourceLanguage', 'Swift')
        root.set('userDefinedModelVersionIdentifier', '')
        return root

    def create_entity_element(self, entity: CoreDataEntity) -> ET.Element:
        """Create XML element for a Core Data entity"""
        entity_elem = ET.Element('entity')
        entity_elem.set('name', entity.name)
        entity_elem.set('representedClassName', entity.class_name)
        entity_elem.set('syncable', 'YES')

        # Add attributes
        for attr in entity.attributes:
            attr_elem = ET.SubElement(entity_elem, 'attribute')
            attr_elem.set('name', attr.name)
            attr_elem.set('optional', 'YES' if attr.optional else 'NO')
            attr_elem.set('attributeType', attr.attr_type)

            if attr.primary_key:
                attr_elem.set('usesScalarValueType', 'NO')

            if attr.indexed:
                attr_elem.set('indexed', 'YES')

        # Add relationships
        for rel in entity.relationships:
            rel_elem = ET.SubElement(entity_elem, 'relationship')
            rel_elem.set('name', rel.name)
            rel_elem.set('optional', 'YES')
            rel_elem.set('toMany', 'YES' if rel.to_many else 'NO')
            rel_elem.set('destinationEntity', rel.destination)

            if rel.inverse:
                rel_elem.set('inverseName', rel.inverse)
                rel_elem.set('inverseEntity', rel.destination)

        return entity_elem

    def format_xml(self, elem: ET.Element, level: int = 0):
        """Recursively format XML with proper indentation"""
        indent = "\n" + "  " * level
        if len(elem):
            if not elem.text or not elem.text.strip():
                elem.text = indent + "  "
            if not elem.tail or not elem.tail.strip():
                elem.tail = indent
            for child in elem:
                self.format_xml(child, level + 1)
            if not elem[-1].tail or not elem[-1].tail.strip():
                elem[-1].tail = indent
        else:
            if level and (not elem.tail or not elem.tail.strip()):
                elem.tail = indent

def main():
    parser = argparse.ArgumentParser(description='Update Core Data model from Swift DTOs')
    parser.add_argument('--source', '-s', required=True, help='Source directory containing Swift DTO files')
    parser.add_argument('--model', '-m', required=True, help='Path to .xcdatamodeld directory')
    parser.add_argument('--verbose', '-v', action='store_true', help='Verbose output')

    args = parser.parse_args()

    print("🏗️  Core Data Model Updater")
    print("============================")

    # Check if source directory exists
    if not os.path.exists(args.source):
        print(f"❌ Source directory does not exist: {args.source}")
        return

    # Parse DTOs
    print(f"📂 Parsing DTOs from: {args.source}")
    parser = DTOParser()
    entities = parser.parse_swift_files(args.source)

    if not entities:
        print("❌ No Core Data entities found in source files")
        return

    print(f"✅ Found {len(entities)} entities:")
    for entity in entities:
        print(f"   • {entity.name}")
        if args.verbose:
            for attr in entity.attributes:
                print(f"     - {attr}")
            for rel in entity.relationships:
                print(f"     → {rel}")

    # Update Core Data model
    print(f"\n📝 Updating model: {args.model}")

    # Debug: Check if the path exists and what's in it
    if not os.path.exists(args.model):
        print(f"❌ Model path does not exist: {args.model}")
        return

    print(f"📁 Model path exists, checking contents...")
    if os.path.isdir(args.model):
        print(f"📁 Directory contents: {os.listdir(args.model)}")

    updater = CoreDataModelUpdater(args.model)
    success = updater.update_model(entities)

    if success:
        print("\n🎉 Core Data model updated successfully!")
        print("\nNext steps:")
        print("1. Open your .xcdatamodeld in Xcode to verify")
        print("2. Set Codegen to 'Manual/None' for each entity")
        print("3. Build your project")
    else:
        print("\n❌ Failed to update Core Data model")

if __name__ == '__main__':
    main()
