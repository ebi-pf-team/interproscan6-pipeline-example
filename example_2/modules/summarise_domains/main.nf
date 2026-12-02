/*
 * Example downstream step: summarise the InterProScan TSV output.
 * Each example has its own copy of this module, so each example works on its own.
 *
 * The Python script is kept next to this file and staged as an input, so the module
 * works in any pipeline without copying the script into that pipeline's bin/ directory.
 */
process SUMMARISE_DOMAINS_PROCESS {
    label     'mem_min'
    label     'time_veryshort'
    container 'python:3.12-slim'

    publishDir "${params.outdir}", mode: 'copy'

    input:
    path tsv
    path script

    output:
    path "domain_architectures.tsv", emit: architectures
    path "signature_counts.tsv",     emit: counts

    script:
    """
    python3 ${script} ${tsv}
    """
}

workflow SUMMARISE_DOMAINS {
    take:
    tsv   // channel: InterProScan TSV output file

    main:
    SUMMARISE_DOMAINS_PROCESS(tsv, file("${moduleDir}/summarise_domains.py"))

    emit:
    architectures = SUMMARISE_DOMAINS_PROCESS.out.architectures
    counts        = SUMMARISE_DOMAINS_PROCESS.out.counts
}
