
## Converter chr to nes tile editor format .nts
# Usage: in cmd: python chrToNtsConverter.py input.chr original.nts
# Returns a new converted nts file converted.nts

import sys
import xml.etree.ElementTree as ET
from pathlib import Path


def chr_to_xml(input_file, original_nts, output_file):
    # Read binary CHR file
    with open(input_file, "rb") as f:
        data = f.read()

    # Load original NTS XML
    tree = ET.parse(original_nts)
    root = tree.getroot()

    # Find the original PatternTables element
    old_pattern_tables = root.find("PatternTables")

    # Create a new PatternTables element
    new_pattern_tables = ET.Element("PatternTables")

    # Create two pattern tables
    for table_index in range(2):
        start = table_index * 0x1000
        end = start + 0x1000

        table_data = data[start:end]

        pattern_table = ET.SubElement(
            new_pattern_tables,
            "PatternTable",
            {"name": ""}
        )

        # Add patterns in groups of 16 bytes
        for i in range(0, len(table_data), 16):
            chunk = table_data[i:i + 16]
            hex_data = chunk.hex().ljust(32, "0")

            ET.SubElement(
                pattern_table,
                "Pattern",
                {"data": hex_data}
            )

    # Replace the original PatternTables
    if old_pattern_tables is not None:
        index = list(root).index(old_pattern_tables)
        root.remove(old_pattern_tables)
        root.insert(index, new_pattern_tables)
    else:
        print("original nts does not contain \"pattern tables\" adding it to end of xml")
        root.append(new_pattern_tables)

    # Format XML
    ET.indent(root, space="    ")

    # Save output
    tree.write(
        output_file,
        encoding="utf-8",
        xml_declaration=True
    )

    print(f"Conversion complete: {output_file}")


if __name__ == "__main__":
    if len(sys.argv) < 3:
        print("Usage: python chr_to_xml.py input.chr original.nts")
        sys.exit(1)

    input_file = sys.argv[1]
    original_nts = sys.argv[2]
    output_file = "converted.nts"

    chr_to_xml(input_file, original_nts, output_file)
