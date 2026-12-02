/*
 * Example pipeline: run InterProScan 6 by calling `nextflow run` inside a process,
 * then pass its results to a downstream step.
 *
 *   FASTA --> RUN_INTERPROSCAN (nextflow run ebi-pf-team/interproscan6) --> SUMMARISE_DOMAINS
 *
 * This is the quick-and-dirty alternative to including InterProScan's workflows (see ../example_1).
 * InterProScan runs as a separate Nextflow pipeline, so this pipeline needs no submodule and
 * no copied lib/, bin/ or assets/ files.
 */
include { SUMMARISE_DOMAINS } from './modules/summarise_domains'

process RUN_INTERPROSCAN {
    // No container: this process runs Nextflow on the host, and that inner Nextflow run
    // starts InterProScan's own containers. Nextflow and Java must be installed on the host.
    // On a cluster, keep this process on the local executor (it only supervises the inner run).
    executor 'local'
    label    'time_long'

    publishDir "${params.outdir}", mode: 'copy', saveAs: { f -> file(f).name }

    input:
    path fasta

    output:
    path "results/*.tsv", emit: tsv
    path "results/*",     emit: all

    script:
    def data_dir = file(params.datadir).toAbsolutePath()   // absolute: the task runs in its own work directory
    """
    export NXF_ANSI_LOG=false     # plain log output, readable in .command.log
    export NXF_SYNTAX_PARSER=v2   # InterProScan needs the v2 parser (the default from Nextflow 26.04)

    ${params.nextflowBin} run ${params.interproscanPipeline} \\
        -r ${params.interproscanVersion} \\
        -profile ${params.interproscanProfile} \\
        --input ${fasta} \\
        --outdir results \\
        --outprefix ${fasta.name} \\
        --applications ${params.applications} \\
        --formats ${params.formats} \\
        --datadir ${data_dir} \\
        --interpro ${params.interpro} \\
        ${params.skipInterproVersionCheck ? '--skip-interpro-version-check' : ''} \\
        ${params.noMatchesApi ? '--no-matches-api' : ''}
    """
}

workflow {
    file(params.datadir).mkdirs()

    RUN_INTERPROSCAN(channel.fromPath(params.input, checkIfExists: true))

    SUMMARISE_DOMAINS(RUN_INTERPROSCAN.out.tsv)
}
