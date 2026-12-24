pipeline {
    agent any

    stages {
        stage('Preparation') {
            steps {
                echo 'Preparation de l environnement Python'
                sh '''
                    python3 -m venv .venv
                    .venv/bin/python -m pip install --upgrade pip
                    .venv/bin/python -m pip install numpy pytest
                '''
            }
        }

        stage('Automated Tests') {
            steps {
                echo 'Execution des tests automatises'
                sh '''
                    .venv/bin/python -m pytest -v --junitxml=rapport-tests.xml
                '''
            }
            post {
                always {
                    junit allowEmptyResults: true, testResults: 'rapport-tests.xml'
                }
            }
        }
    }

    post {
        success {
            echo 'SUCCESS : Tous les tests sont passes.'
        }
        failure {
            echo 'FAILURE : Au moins un test a echoue.'
        }
    }
}
