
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

        // Correct working Ansible inventory
        ANSIBLE_INVENTORY  = '/var/lib/jenkins/ansible/inventory.ini'

        // Existing Ansible playbook
        ANSIBLE_PLAYBOOK   = '/home/ubuntu/portfolio/ansible/deploy.yml'
    }

    stages {

        stage('1. Checkout Source Code') {
            steps {
                checkout scm

                sh '''
                    echo "GitHub checkout successful"
                    pwd
                    ls -la
                '''
            }
        }

        stage('2. Validate Source Code') {
            steps {
                sh '''
                    set -eu

                    echo "Checking portfolio files..."

                    test -f index.html
                    test -f styles.css
                    test -f Dockerfile

                    echo "Checking Ansible files..."

                    test -r "$ANSIBLE_INVENTORY"
                    test -r "$ANSIBLE_PLAYBOOK"

                    echo "All required files validated."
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

                    echo "Docker image build successful."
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

                    echo "Testing website..."

                    curl --fail --retry 5 --retry-delay 2 \
                        http://127.0.0.1:${TEST_PORT}/

                    echo "Docker container test successful."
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

                    echo "Docker Hub push successful."
                '''
            }
        }

        stage('7. Deploy Using Ansible') {
            steps {
                sh '''
                    set -eu

                    echo "Checking SSH key..."

                    test -r /var/lib/jenkins/.ssh/id_ed25519

                    echo "Checking Ansible connectivity..."

                    ansible webservers \
                        -i "$ANSIBLE_INVENTORY" \
                        -m ping

                    echo "Starting deployment..."

                    ansible-playbook \
                        -i "$ANSIBLE_INVENTORY" \
                        "$ANSIBLE_PLAYBOOK" \
                        -e "image_tag=${IMAGE_TAG}" \
                        -e "docker_image=${DOCKERHUB_USERNAME}/${IMAGE_NAME}"

                    echo "Ansible deployment successful."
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
            echo 'SUCCESS: All CI/CD stages completed!'
            echo 'Portfolio deployed successfully.'
        }

        failure {
            echo 'FAILED: Check Jenkins Console Output.'
        }
    }
}
