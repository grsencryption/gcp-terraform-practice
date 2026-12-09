pipeline {
    agent { label 'linux' }

    options {
        disableConcurrentBuilds()
        skipDefaultCheckout(true)
    }

    parameters {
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
                sh '''
                    set -eu
                    terraform init -no-color
                    terraform validate -no-color
                '''
            }
        }

        stage('Plan') {
            steps {
                sh 'terraform plan -no-color -lock-timeout=5m -out=tfplan'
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
                sh 'terraform apply -no-color -lock-timeout=5m tfplan'
            }
        }
    }

    post {
        always {
            sh 'rm -f tfplan'
        }
    }
}