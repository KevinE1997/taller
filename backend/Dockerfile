# backend/Dockerfile

# Use a lightweight Node image
FROM node:22-alpine

# Working directory inside the container
WORKDIR /app


COPY package*.json ./

# Install dependencies
RUN npm install

# Copy the rest of the code
COPY . .

# Expose the port where Express runs
EXPOSE 3000

# Command to start
CMD ["node", "index.js"]