
pipeline {
    agent any

    environment {
        DOCKERHUB_USERNAME = 'vasanthapandi'
        IMAGE_NAME = 'portfolio'
        TEST_CONTAINER = 'portfolio-ci-test'
        TEST_PORT = '8081'
        ANSIBLE_INVENTORY = '/var/lib/jenkins/ansible/inventory.ini'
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
                    test -f Dockerfile
                    test -f ansible/deploy.yml

                    echo "Portfolio source validation successful"
                '''
            }
        }

        stage('Build Docker Image') {
            steps {
                sh '''
                    set -e

                    docker build \
                      -t ${DOCKERHUB_USERNAME}/${IMAGE_NAME}:${BUILD_NUMBER} .

                    docker tag \
                      ${DOCKERHUB_USERNAME}/${IMAGE_NAME}:${BUILD_NUMBER} \
                      ${DOCKERHUB_USERNAME}/${IMAGE_NAME}:latest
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

                    sleep 5

                    curl --fail --retry 5 --retry-delay 2 \
                      http://localhost:${TEST_PORT}/

                    curl --fail \
                      http://localhost:${TEST_PORT}/styles.css

                    echo "Container testing successful"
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

                    test -f "${ANSIBLE_INVENTORY}"
                    test -f "${WORKSPACE}/ansible/deploy.yml"

                    ansible-playbook \
                      -i "${ANSIBLE_INVENTORY}" \
                      "${WORKSPACE}/ansible/deploy.yml" \
                      -e "image_tag=${BUILD_NUMBER}" \
                      -e "docker_image=${DOCKERHUB_USERNAME}/${IMAGE_NAME}"
                '''
            }
        }
    }

    post {
        always {
            sh '''
                docker rm -f ${TEST_CONTAINER} || true
                docker logout || true
            '''
        }

        success {
            echo 'Portfolio CI/CD pipeline completed successfully!'
            echo 'Website deployment completed.'
        }

        failure {
            echo 'Pipeline failed. Check Console Output for the failed stage.'
        }
    }
}
