FROM nginx:alpine
COPY index.html style.css app.js report.html report.js /usr/share/nginx/html/
# data/ is the shared petdata volume, mounted read-only by docker-compose.yml
CMD ["nginx", "-g", "daemon off;"]
