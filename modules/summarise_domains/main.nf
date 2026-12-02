process SUMMARISE_DOMAINS {
    // Example downstream step: summarise the InterProScan TSV output
    label     'mem_min'
    label     'time_veryshort'
    container 'python:3.12-slim'

    publishDir "${params.outdir}", mode: 'copy'

    input:
    path tsv

    output:
    path "domain_architectures.tsv", emit: architectures
    path "signature_counts.tsv",     emit: counts

    script:
    """
    summarise_domains.py ${tsv}
    """
}
