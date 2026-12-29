FROM node:22-alpine
WORKDIR /app
COPY package.json ./
RUN npm install --omit=dev
COPY index.js referrals.js ./
EXPOSE 3001
CMD ["node", "index.js"]
