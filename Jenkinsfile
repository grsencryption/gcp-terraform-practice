pipeline {
    agent any

    options {
        disableConcurrentBuilds()
        skipDefaultCheckout(true)
    }

    parameters {
        choice(
            name: 'Action',
            choices: ['apply','destroy'],
            description: 'Choose the terraform operation'
        )
        string(
            name: 'GCP_PROJECT_ID',
            defaultValue: '',
            trim: true,
            description: 'GCP project where Terraform will create the three VMs'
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
                        error('Run Build with Parameters and enter GCP_PROJECT_ID.')
                    }
                    env.TF_VAR_project_id = params.GCP_PROJECT_ID.trim()
                }
            }
        }

        stage('Init and Validate') {
    steps {
        bat 'terraform version'
        bat 'terraform init -no-color'
        bat 'terraform validate -no-color'
    }
}

        stage('Plan') {
            steps {
                bat 'terraform plan -no-color -lock-timeout=5m -out=tfplan'
            }
        }

        stage('Approve') {
            steps {
                timeout(time: 30, unit: 'MINUTES') {
                    input message: "Apply the Terraform plan to ${env.TF_VAR_project_id}?",
                          ok: 'Apply'
                }
            }
        }

        stage('Apply') {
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