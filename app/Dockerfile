# Imagen pequeña y sin root: dos puntos que suelen preguntar en entrevistas
FROM node:20-alpine
WORKDIR /app
COPY package.json ./
COPY server.js ./
USER node
EXPOSE 8080
CMD ["node", "server.js"]
