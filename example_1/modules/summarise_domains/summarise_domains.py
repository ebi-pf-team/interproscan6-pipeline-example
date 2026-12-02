#!/usr/bin/env python3
"""Summarise InterProScan 6 TSV output.

Writes two files:
  domain_architectures.tsv  one row per protein, listing its matches in sequence order
  signature_counts.tsv      number of proteins matched by each signature
"""
import argparse
import csv
from collections import defaultdict


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("tsv", help="InterProScan 6 TSV output file")
    parser.add_argument("--architectures", default="domain_architectures.tsv")
    parser.add_argument("--counts", default="signature_counts.tsv")
    args = parser.parse_args()

    lengths = {}
    matches = defaultdict(list)   # protein -> [(start, end, analysis, signature, entry)]
    proteins = defaultdict(set)   # (analysis, signature, description, entry) -> {protein}

    with open(args.tsv) as fh:
        for row in csv.reader(fh, delimiter="\t"):
            if not row or row[0].startswith("#"):
                continue
            protein, _md5, length, analysis, signature, description, start, end = row[:8]
            entry = row[11] if len(row) > 11 else "-"
            lengths[protein] = length
            matches[protein].append((int(start), int(end), analysis, signature, entry))
            proteins[(analysis, signature, description, entry)].add(protein)

    with open(args.architectures, "w", newline="") as fh:
        writer = csv.writer(fh, delimiter="\t")
        writer.writerow(["protein", "length", "match_count", "architecture"])
        for protein in sorted(matches):
            hits = sorted(set(matches[protein]))
            architecture = " | ".join(f"{sig}[{start}-{end}]" for start, end, _a, sig, _e in hits)
            writer.writerow([protein, lengths[protein], len(hits), architecture])

    with open(args.counts, "w", newline="") as fh:
        writer = csv.writer(fh, delimiter="\t")
        writer.writerow(["analysis", "signature", "description", "interpro_entry", "protein_count"])
        for key, prots in sorted(proteins.items(), key=lambda kv: (-len(kv[1]), kv[0])):
            writer.writerow([*key, len(prots)])


if __name__ == "__main__":
    main()
