#!/usr/bin/env python3

import re
import sys
from pathlib import Path
from collections import Counter


# ============================================================
# LEF PARSING
# ============================================================

def parse_lef_units(tech_lef):
    """
    Read DATABASE MICRONS from the technology LEF.
    """

    text = Path(tech_lef).read_text(errors="ignore")

    match = re.search(
        r"DATABASE\s+MICRONS\s+([0-9.eE+-]+)\s*;",
        text,
        re.IGNORECASE,
    )

    if not match:
        raise RuntimeError(
            f"Could not find 'DATABASE MICRONS' in {tech_lef}"
        )

    return float(match.group(1))


def parse_macro_lef(macro_lef):
    """
    Parse standard-cell MACRO definitions from the macro LEF.

    For every macro:

        MACRO <cell_name>
            ...
            SIZE <width> BY <height> ;
            ...
        END <cell_name>

    area = width * height

    Returned dictionary:

        {
            "EDFFTRX4": area_in_um2,
            "MXI2X1": area_in_um2,
            ...
        }
    """

    text = Path(macro_lef).read_text(errors="ignore")

    cell_areas = {}

    # Match every LEF MACRO block.
    macro_pattern = re.compile(
        r"^\s*MACRO\s+([A-Za-z_][A-Za-z0-9_$]*)\s*\n"
        r"(.*?)"
        r"^\s*END\s+\1\s*$",
        re.IGNORECASE | re.MULTILINE | re.DOTALL,
    )

    for match in macro_pattern.finditer(text):

        cell_name = match.group(1)
        body = match.group(2)

        size_match = re.search(
            r"\bSIZE\s+"
            r"([0-9.eE+-]+)\s+BY\s+"
            r"([0-9.eE+-]+)\s*;",
            body,
            re.IGNORECASE,
        )

        if not size_match:
            continue

        width = float(size_match.group(1))
        height = float(size_match.group(2))

        cell_areas[cell_name] = width * height

    return cell_areas


# ============================================================
# VERILOG NETLIST PARSING
# ============================================================

def remove_verilog_comments(text):
    """
    Remove // and /* */ comments from Verilog text.
    """

    # Remove block comments.
    text = re.sub(
        r"/\*.*?\*/",
        "",
        text,
        flags=re.DOTALL,
    )

    # Remove single-line comments.
    text = re.sub(
        r"//.*?$",
        "",
        text,
        flags=re.MULTILINE,
    )

    return text


def parse_netlist(netlist_file):
    """
    Parse a Genus mapped Verilog netlist and count
    standard-cell instances.

    Important:
    The parser recognizes instances such as:

        EDFFTRX4 U123 (...);
        MXI2X1 U456 (...);
        NAND2X2 U789 (...);

    It does NOT rely on whether the cell name contains
    a particular suffix such as X1/X2/X4.

    Returns:

        Counter({
            "EDFFTRX4": 32,
            "MXI2X1": 19,
            ...
        })
    """

    text = Path(netlist_file).read_text(errors="ignore")

    text = remove_verilog_comments(text)

    counts = Counter()

    # --------------------------------------------------------
    # Verilog keywords that cannot be cell names.
    # --------------------------------------------------------

    keywords = {
        "module",
        "endmodule",
        "input",
        "output",
        "inout",
        "wire",
        "tri",
        "reg",
        "logic",
        "integer",
        "parameter",
        "localparam",
        "assign",
        "always",
        "always_ff",
        "always_comb",
        "always_latch",
        "begin",
        "end",
        "if",
        "else",
        "case",
        "endcase",
        "generate",
        "endgenerate",
        "genvar",
        "for",
        "initial",
    }

    # --------------------------------------------------------
    # First identify module bodies.
    #
    # We only want instances inside the design module.
    # --------------------------------------------------------

    module_pattern = re.compile(
        r"\bmodule\s+"
        r"[A-Za-z_][A-Za-z0-9_$]*"
        r".*?"
        r"\bendmodule\b",
        re.IGNORECASE | re.DOTALL,
    )

    modules = module_pattern.findall(text)

    if not modules:
        raise RuntimeError(
            f"No Verilog module found in {netlist_file}"
        )

    # --------------------------------------------------------
    # Parse each module.
    # --------------------------------------------------------

    for module_text in modules:

        # Remove the module declaration itself.
        module_text = re.sub(
            r"^\s*module\b.*?;",
            "",
            module_text,
            count=1,
            flags=re.IGNORECASE | re.DOTALL,
        )

        # Remove endmodule.
        module_text = re.sub(
            r"\bendmodule\b",
            "",
            module_text,
            flags=re.IGNORECASE,
        )

        # ----------------------------------------------------
        # Match a cell instance.
        #
        # Example:
        #
        # EDFFTRX4 count_reg_0 (
        #     .CK(clk),
        #     .D(n1),
        #     .E(en),
        #     ...
        # );
        #
        # Also supports escaped identifiers and instances
        # where whitespace/newlines vary.
        # ----------------------------------------------------

        instance_pattern = re.compile(
            r"(?m)^\s*"
            r"([A-Za-z_][A-Za-z0-9_$]*)"
            r"\s+"
            r"(\\[^\s]+|[A-Za-z_][A-Za-z0-9_$]*)"
            r"\s*"
            r"\(",
        )

        for match in instance_pattern.finditer(module_text):

            cell_name = match.group(1)

            if cell_name.lower() in keywords:
                continue

            counts[cell_name] += 1

    return counts


# ============================================================
# CELL CLASSIFICATION
# ============================================================

def classify_cell(cell_name):
    """
    Classify standard cells into sequential or combinational.

    This is intentionally conservative.

    Common sequential-cell prefixes in the supplied
    GPDK045 library include:

        DFF
        EDFF
        SDFF
        TLAT
        LATCH

    The function is case-insensitive.
    """

    name = cell_name.upper()

    sequential_prefixes = (
        "DFF",
        "EDFF",
        "SDFF",
        "TLAT",
        "LAT",
        "LATCH",
    )

    if name.startswith(sequential_prefixes):
        return "sequential"

    return "combinational"


# ============================================================
# AREA CALCULATION
# ============================================================

def calculate_area(cell_counts, cell_areas):
    """
    Calculate total physical cell area.

    Returns:

        total_area
        rows
        missing
        sequential_area
        combinational_area
    """

    total_area = 0.0
    sequential_area = 0.0
    combinational_area = 0.0

    rows = []
    missing = []

    for cell_name, count in sorted(cell_counts.items()):

        if cell_name not in cell_areas:
            missing.append(cell_name)
            continue

        unit_area = cell_areas[cell_name]

        total = count * unit_area

        cell_class = classify_cell(cell_name)

        rows.append(
            (
                cell_name,
                count,
                unit_area,
                total,
                cell_class,
            )
        )

        total_area += total

        if cell_class == "sequential":
            sequential_area += total
        else:
            combinational_area += total

    return (
        total_area,
        rows,
        missing,
        sequential_area,
        combinational_area,
    )


# ============================================================
# REPORT
# ============================================================

def print_report(
    netlist_file,
    tech_lef,
    macro_lef,
    db_units,
    cell_areas,
    cell_counts,
    total_area,
    rows,
    missing,
    sequential_area,
    combinational_area,
):

    mapped_instances = sum(cell_counts.values())

    mapped_rows = sum(
        row[1]
        for row in rows
    )

    print("=" * 80)
    print("PHYSICAL CELL AREA REPORT")
    print("=" * 80)

    print(f"Mapped netlist   : {netlist_file}")
    print(f"Technology LEF   : {tech_lef}")
    print(f"Macro LEF        : {macro_lef}")
    print(f"Database units   : {db_units}")
    print(f"LEF cells parsed : {len(cell_areas)}")
    print(f"Cell types found : {len(cell_counts)}")
    print(f"Instances found  : {mapped_instances}")

    print()

    print("CELL CLASSIFICATION")
    print("-" * 80)

    sequential_instances = sum(
        row[1]
        for row in rows
        if row[4] == "sequential"
    )

    combinational_instances = sum(
        row[1]
        for row in rows
        if row[4] == "combinational"
    )

    print(
        f"Sequential cells     : {sequential_instances}"
    )

    print(
        f"Combinational cells  : {combinational_instances}"
    )

    print(
        f"Mapped cells total   : {mapped_rows}"
    )

    print()

    print("CELL AREA BREAKDOWN")
    print("-" * 80)

    print(
        f"{'CELL':<22}"
        f"{'COUNT':>8}"
        f"{'UNIT AREA':>16}"
        f"{'TOTAL AREA':>18}"
    )

    print(
        f"{'':<22}"
        f"{'':>8}"
        f"{'(um^2)':>16}"
        f"{'(um^2)':>18}"
    )

    print("-" * 80)

    for cell_name, count, unit_area, total, cell_class in rows:

        print(
            f"{cell_name:<22}"
            f"{count:>8}"
            f"{unit_area:>16.4f}"
            f"{total:>18.4f}"
        )

    print("-" * 80)

    print(
        f"SEQUENTIAL AREA     : "
        f"{sequential_area:.4f} um^2"
    )

    print(
        f"COMBINATIONAL AREA  : "
        f"{combinational_area:.4f} um^2"
    )

    print()

    print(
        f"TOTAL CELL AREA     : "
        f"{total_area:.4f} um^2"
    )

    print(
        f"TOTAL CELL AREA     : "
        f"{total_area / 1_000_000:.8f} mm^2"
    )

    print()

    # --------------------------------------------------------
    # Missing cells
    # --------------------------------------------------------

    if missing:

        print("=" * 80)
        print("UNMAPPED CELL TYPES")
        print("=" * 80)

        for cell_name in missing:
            print(
                f"{cell_name:<25}"
                f"{cell_counts[cell_name]:>8}"
            )

        print()
        print(
            f"WARNING: {sum(cell_counts[c] for c in missing)} "
            f"instances could not be mapped to LEF."
        )

    else:

        print("All mapped cells found in macro LEF.")

    # --------------------------------------------------------
    # Consistency check
    # --------------------------------------------------------

    print()
    print("=" * 80)
    print("CONSISTENCY CHECK")
    print("=" * 80)

    unmapped_instances = sum(
        cell_counts[c]
        for c in missing
    )

    print(
        f"Netlist instances       : "
        f"{mapped_instances}"
    )

    print(
        f"LEF-mapped instances    : "
        f"{mapped_rows}"
    )

    print(
        f"Unmapped instances      : "
        f"{unmapped_instances}"
    )

    if unmapped_instances == 0:

        print(
            "STATUS                  : PASS"
        )

    else:

        print(
            "STATUS                  : FAIL"
        )

    print("=" * 80)


# ============================================================
# MAIN
# ============================================================

def main():

    if len(sys.argv) != 4:

        print(
            "Usage:"
        )

        print(
            "  python3 extract_area.py "
            "<mapped_netlist.v> "
            "<tech.lef> "
            "<macro.lef>"
        )

        sys.exit(1)

    netlist_file = Path(sys.argv[1])
    tech_lef = Path(sys.argv[2])
    macro_lef = Path(sys.argv[3])

    # --------------------------------------------------------
    # Validate files.
    # --------------------------------------------------------

    if not netlist_file.exists():

        raise FileNotFoundError(
            f"Mapped netlist not found: {netlist_file}"
        )

    if not tech_lef.exists():

        raise FileNotFoundError(
            f"Technology LEF not found: {tech_lef}"
        )

    if not macro_lef.exists():

        raise FileNotFoundError(
            f"Macro LEF not found: {macro_lef}"
        )

    # --------------------------------------------------------
    # Parse LEF.
    # --------------------------------------------------------

    db_units = parse_lef_units(
        tech_lef
    )

    cell_areas = parse_macro_lef(
        macro_lef
    )

    if not cell_areas:

        raise RuntimeError(
            f"No MACRO cells with SIZE information "
            f"were found in {macro_lef}"
        )

    # --------------------------------------------------------
    # Parse mapped netlist.
    # --------------------------------------------------------

    cell_counts = parse_netlist(
        netlist_file
    )

    if not cell_counts:

        raise RuntimeError(
            f"No standard-cell instances found in "
            f"{netlist_file}"
        )

    # --------------------------------------------------------
    # Calculate area.
    # --------------------------------------------------------

    (
        total_area,
        rows,
        missing,
        sequential_area,
        combinational_area,
    ) = calculate_area(
        cell_counts,
        cell_areas,
    )

    # --------------------------------------------------------
    # Print report.
    # --------------------------------------------------------

    print_report(
        netlist_file=netlist_file,
        tech_lef=tech_lef,
        macro_lef=macro_lef,
        db_units=db_units,
        cell_areas=cell_areas,
        cell_counts=cell_counts,
        total_area=total_area,
        rows=rows,
        missing=missing,
        sequential_area=sequential_area,
        combinational_area=combinational_area,
    )


    if missing:
        raise SystemExit("Incomplete LEF coverage")


if __name__ == "__main__":
    main()
