
pipeline {
    agent any

    environment {
        DOCKERHUB_USERNAME = 'vasanthapandi'
        IMAGE_NAME = 'portfolio'
        TEST_CONTAINER = 'portfolio-ci-test'
        TEST_PORT = '8081'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Validate Source') {
            steps {
                sh '''
                    set -e
                    test -f index.html
                    test -f styles.css
                    echo "Portfolio files verified"
                '''
            }
        }

        stage('Build Docker Image') {
            steps {
                sh '''
                    set -e
                    docker build -t ${DOCKERHUB_USERNAME}/${IMAGE_NAME}:${BUILD_NUMBER} .
                    docker tag ${DOCKERHUB_USERNAME}/${IMAGE_NAME}:${BUILD_NUMBER} ${DOCKERHUB_USERNAME}/${IMAGE_NAME}:latest
                '''
            }
        }

        stage('Test Container') {
            steps {
                sh '''
                    set -e

                    docker rm -f ${TEST_CONTAINER} || true

                    docker run -d \
                        --name ${TEST_CONTAINER} \
                        -p ${TEST_PORT}:80 \
                        ${DOCKERHUB_USERNAME}/${IMAGE_NAME}:${BUILD_NUMBER}

                    sleep 3

                    curl --fail http://localhost:${TEST_PORT}/
                    curl --fail http://localhost:${TEST_PORT}/styles.css

                    echo "Docker container test passed"
                '''
            }
        }

        stage('Docker Hub Login') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub-creds',
                    usernameVariable: 'DOCKER_USER',
                    passwordVariable: 'DOCKER_PASS'
                )]) {
                    sh '''
                        set +x
                        echo "$DOCKER_PASS" | docker login \
                            --username "$DOCKER_USER" \
                            --password-stdin
                    '''
                }
            }
        }

        stage('Push Docker Image') {
            steps {
                sh '''
                    set -e
                    docker push ${DOCKERHUB_USERNAME}/${IMAGE_NAME}:${BUILD_NUMBER}
                    docker push ${DOCKERHUB_USERNAME}/${IMAGE_NAME}:latest
                '''
            }
        }

        stage('Deploy with Ansible') {
            steps {
                sh '''
                    set -e

                    ansible-playbook \
                        -i /var/lib/jenkins/ansible/inventory.ini \
                        /var/lib/jenkins/ansible/deploy.yml \
                        -e image_tag=${BUILD_NUMBER} \
                        -e docker_image=${DOCKERHUB_USERNAME}/${IMAGE_NAME}
                '''
            }
        }
    }

    post {
        always {
            sh '''
                docker rm -f ${TEST_CONTAINER} || true
            '''
        }
    }
}
