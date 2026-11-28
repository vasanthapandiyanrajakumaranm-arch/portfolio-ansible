FROM nginx:alpine
LABEL maintainer="Portfolio CI/CD lab"
COPY . /usr/share/nginx/html/
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]