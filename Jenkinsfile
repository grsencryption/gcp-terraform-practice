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
            description: 'Choose the Terraform operation'
        )
        string(
            name: 'GCP_PROJECT_ID',
            defaultValue: '',
            trim: true,
            description: 'GCP project ID for this Terraform state'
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
                    if (!params.GCP_PROJECT_ID?.trim()) {
                        error('Use Build with Parameters and enter GCP_PROJECT_ID.')
                    }
                    env.TF_VAR_project_id = params.GCP_PROJECT_ID.trim()
                }
            }
        }

        stage('Init and Validate') {
            steps {
                bat 'terraform init -no-color'
                bat 'terraform validate -no-color'
            }
        }

        stage('Check Destroy State') {
    when {
        expression { params.ACTION == 'destroy' }
    }
    steps {
        echo "Destroy requested for ${params.GCP_PROJECT_ID}"
        bat 'cd'
        bat 'terraform workspace show'
        bat 'terraform state list'
    }
}

        stage('Plan') {
            steps {
                script {
                    if (params.ACTION == 'destroy') {
                        bat 'terraform plan -destroy -no-color -lock-timeout=5m -out=tfplan'
                    } else {
                        bat 'terraform plan -no-color -lock-timeout=5m -out=tfplan'
                    }
                }
            }
        }

        stage('Approve') {
            steps {
                timeout(time: 30, unit: 'MINUTES') {
                    input(
                        message: "Review the Plan stage. Approve ${params.ACTION} for project ${env.TF_VAR_project_id}?",
                        ok: "Approve ${params.ACTION}"
                    )
                }
            }
        }

        stage('Execute approved plan') {
            steps {
                bat 'terraform apply -no-color -lock-timeout=5m tfplan'
            }
        }
    }

    post {
        always {
            bat 'if exist tfplan del /q tfplan'
        }
    }
}