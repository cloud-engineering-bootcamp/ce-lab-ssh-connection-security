   # Create .ssh directory if it doesn't exist
   mkdir -p ~/.ssh
   
   # Edit config file
   nano ~/.ssh/config

   # Week 2 EC2 Instance
   Host bootcamp-web
       HostName 100.53.139.67
       User ec2-user
       IdentityFile ~/.ssh/bootcamp-week2-key.pem
       ServerAliveInterval 60
       ServerAliveCountMax 3