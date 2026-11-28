
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        DOCKERHUB_USERNAME = 'vasanthapandi'
        IMAGE_NAME         = 'portfolio'
        IMAGE_TAG          = "${BUILD_NUMBER}"

        DOCKER_CREDENTIALS = 'dockerhub-creds'
        TEST_CONTAINER     = 'portfolio-ci-test'
        TEST_PORT          = '8081'

        ANSIBLE_INVENTORY  = '/home/ubuntu/portfolio/ansible/inventory.ini'
        ANSIBLE_PLAYBOOK   = '/home/ubuntu/portfolio/ansible/deploy.yml'
    }

    stages {

        stage('1. Checkout Source Code') {
            steps {
                echo 'Checking out source code from GitHub'
                checkout scm

                sh '''
                    echo "Current workspace:"
                    pwd
                    ls -la
                '''
            }
        }

        stage('2. Validate Source Code') {
            steps {
                sh '''
                    set -eu

                    echo "Validating portfolio files..."

                    test -f index.html
                    test -f styles.css
                    test -f Dockerfile

                    echo "Validating Ansible files..."

                    test -f "$ANSIBLE_INVENTORY"
                    test -f "$ANSIBLE_PLAYBOOK"

                    echo "All required files are available."
                '''
            }
        }

        stage('3. Build Docker Image') {
            steps {
                sh '''
                    set -eu

                    docker build \
                        -t ${DOCKERHUB_USERNAME}/${IMAGE_NAME}:${IMAGE_TAG} \
                        -t ${DOCKERHUB_USERNAME}/${IMAGE_NAME}:latest \
                        .

                    echo "Docker image built successfully."
                '''
            }
        }

        stage('4. Test Docker Container') {
            steps {
                sh '''
                    set -eu

                    docker rm -f ${TEST_CONTAINER} || true

                    docker run -d \
                        --name ${TEST_CONTAINER} \
                        -p ${TEST_PORT}:80 \
                        ${DOCKERHUB_USERNAME}/${IMAGE_NAME}:${IMAGE_TAG}

                    echo "Waiting for Nginx..."

                    sleep 5

                    docker ps --filter name=${TEST_CONTAINER}

                    curl --fail --retry 5 --retry-delay 2 \
                        http://127.0.0.1:${TEST_PORT}/

                    echo "Website test successful."
                '''
            }
        }

        stage('5. Docker Hub Login') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: "${DOCKER_CREDENTIALS}",
                        usernameVariable: 'DOCKER_USER',
                        passwordVariable: 'DOCKER_PASS'
                    )
                ]) {
                    sh '''
                        set +x

                        echo "$DOCKER_PASS" | docker login \
                            --username "$DOCKER_USER" \
                            --password-stdin
                    '''
                }
            }
        }

        stage('6. Push Image to Docker Hub') {
            steps {
                sh '''
                    set -eu

                    docker push ${DOCKERHUB_USERNAME}/${IMAGE_NAME}:${IMAGE_TAG}
                    docker push ${DOCKERHUB_USERNAME}/${IMAGE_NAME}:latest

                    echo "Images pushed successfully."
                '''
            }
        }

        stage('7. Deploy Using Ansible') {
            steps {
                sh '''
                    set -eu

                    ansible-playbook \
                        -i "$ANSIBLE_INVENTORY" \
                        "$ANSIBLE_PLAYBOOK" \
                        -e "image_tag=${IMAGE_TAG}" \
                        -e "docker_image=${DOCKERHUB_USERNAME}/${IMAGE_NAME}"

                    echo "Deployment completed."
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
            echo 'SUCCESS: CI/CD pipeline completed.'
            echo 'Portfolio has been deployed.'
        }

        failure {
            echo 'FAILURE: Check Jenkins Console Output.'
        }
    }
}
