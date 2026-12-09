pipeline {
    agent any

    options {
        disableConcurrentBuilds()
        skipDefaultCheckout(true)
    }

    parameters {
        choice(
            name: 'ACTION',
            choices: ['apply', 'destroy'],
            description: 'Choose the Terraform action'
        )
        string(
            name: 'GCP_PROJECT_ID',
            defaultValue: '',
            trim: true,
            description: 'Enter the GCP project ID used for these VMs'
        )
    }

    environment {
        TF_IN_AUTOMATION   = 'true'
        TF_INPUT           = 'false'
        TF_VAR_subnet_name = 'default'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm

                script {
                    def projectId = params.GCP_PROJECT_ID?.trim()
                    if (!projectId) {
                        error('Open Build with Parameters and enter GCP_PROJECT_ID.')
                    }
                    env.TF_VAR_project_id = projectId
                }

                echo "Action: ${params.ACTION} | Project: ${env.TF_VAR_project_id}"
                echo "Jenkins directory: ${pwd()}"
            }
        }

        stage('Init and Validate') {
            steps {
                bat 'terraform init -no-color'
                bat 'terraform validate -no-color'
                bat 'terraform workspace show'
            }
        }

        stage('Check Destroy State') {
            when {
                expression { params.ACTION == 'destroy' }
            }
            steps {
                script {
                    // The leading @ keeps the command itself out of captured stdout.
                    def resources = bat(
                        script: '@terraform state list',
                        returnStdout: true
                    ).trim()

                    if (!resources) {
                        error('Destroy stopped: this Terraform state tracks no resources. Check the backend and workspace used by the apply build.')
                    }

                    echo "Resources in the current Terraform state:\n${resources}"
                }
            }
        }

        stage('Plan') {
            steps {
                script {
                    def planCommand = params.ACTION == 'destroy'
                        ? 'terraform plan -destroy -detailed-exitcode -lock-timeout=5m -no-color -out=tfplan'
                        : 'terraform plan -detailed-exitcode -lock-timeout=5m -no-color -out=tfplan'

                    def result = bat(script: planCommand, returnStatus: true)

                    switch (result) {
                        case 0:
                            env.HAS_CHANGES = 'false'
                            echo "Terraform found no changes for ${params.ACTION}."
                            break
                        case 2:
                            env.HAS_CHANGES = 'true'
                            break
                        default:
                            error("Terraform plan failed with exit code ${result}. See the Terraform error above.")
                    }
                }
            }
        }

        stage('Approve') {
            when {
                environment name: 'HAS_CHANGES', value: 'true'
            }
            steps {
                timeout(time: 30, unit: 'MINUTES') {
                    input(
                        message: "Review the Plan output. Approve ${params.ACTION} for ${env.TF_VAR_project_id}?",
                        ok: "Approve ${params.ACTION}"
                    )
                }
            }
        }

        stage('Execute Approved Plan') {
            when {
                environment name: 'HAS_CHANGES', value: 'true'
            }
            steps {
                bat 'terraform apply -lock-timeout=5m -no-color tfplan'
            }
        }
    }

    post {
        always {
            bat 'if exist tfplan del /q tfplan'
        }
    }
}