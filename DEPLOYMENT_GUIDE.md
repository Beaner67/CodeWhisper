# 🚀 CODEWHISPER Deployment Checklist & Guide

## 📋 Pre-Deployment Checklist

### ✅ Environment Setup
- [ ] Python 3.8+ installed
- [ ] Ollama installed and running
- [ ] Required Python packages installed
- [ ] GPU drivers installed (NVIDIA)
- [ ] CUDA toolkit installed (if using GPU)

### ✅ Model Configuration
- [ ] AI model downloaded (qwen2.5-coder:14b or 7b)
- [ ] Model loaded in Ollama
- [ ] Environment variables configured
- [ ] GPU acceleration enabled (if available)

### ✅ Application Configuration
- [ ] Flask app configured for production
- [ ] CORS settings configured
- [ ] Error handling implemented
- [ ] Logging configured
- [ ] Static files properly served

### ✅ Security Considerations
- [ ] API endpoints secured (if needed)
- [ ] Input validation implemented
- [ ] Rate limiting configured
- [ ] Environment variables secured

### ✅ Performance Optimization
- [ ] GPU memory optimized
- [ ] Model context size configured
- [ ] Response timeouts set
- [ ] Caching implemented (if needed)

### ✅ Monitoring & Logging
- [ ] Health check endpoint working
- [ ] Error logging configured
- [ ] Performance monitoring in place
- [ ] System resource monitoring

## 🚀 Deployment Options

### Option 1: Development Deployment
```bash
# Simple Flask development server
python app.py
```

### Option 2: Production Deployment with Gunicorn
```bash
# Install Gunicorn
pip install gunicorn

# Run with Gunicorn
gunicorn -w 4 -b 0.0.0.0:5000 app:app
```

### Option 3: Docker Deployment
```dockerfile
# Create Dockerfile
FROM python:3.9-slim

WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt

COPY . .
EXPOSE 5000

CMD ["python", "app.py"]
```

### Option 4: Systemd Service (Linux)
```ini
# Create /etc/systemd/system/codewhisper.service
[Unit]
Description=CODEWHISPER AI Code Explanation Tool
After=network.target ollama.service

[Service]
Type=simple
User=youruser
WorkingDirectory=/path/to/codewhisper
Environment="PATH=/home/youruser/.local/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin"
ExecStart=/usr/bin/python3 app.py
Restart=always

[Install]
WantedBy=multi-user.target
```

## 🔧 Production Configuration

### Environment Variables for Production
```env
# Production settings
DEBUG=False
HOST=0.0.0.0
PORT=5000

# Security
SECRET_KEY=your-secret-key-here

# Performance
WORKERS=4
TIMEOUT=300

# Logging
LOG_LEVEL=INFO
LOG_FILE=/var/log/codewhisper.log
```

### Nginx Reverse Proxy Configuration
```nginx
# /etc/nginx/sites-available/codewhisper
server {
    listen 80;
    server_name your-domain.com;

    location / {
        proxy_pass http://127.0.0.1:5000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    # WebSocket support for streaming
    location /explain-stream {
        proxy_pass http://127.0.0.1:5000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_read_timeout 86400;
    }
}
```

## 📊 Monitoring & Maintenance

### Health Checks
```bash
# Basic health check
curl http://localhost:5000/health

# Detailed monitoring
./monitor.sh

# Comprehensive testing
./comprehensive_test.sh
```

### Log Rotation
```bash
# Logrotate configuration
/var/log/codewhisper.log {
    daily
    missingok
    rotate 30
    compress
    delaycompress
    notifempty
    create 644 user group
}
```

### Backup Strategy
```bash
# Backup important files
tar -czf codewhisper-backup-$(date +%Y%m%d).tar.gz \
    app.py \
    backend/ \
    frontend/ \
    requirements.txt \
    .env.example \
    --exclude=.env
```

## 🔍 Troubleshooting Production Issues

### Common Issues & Solutions

#### 1. High Memory Usage
```bash
# Check memory usage
nvidia-smi
free -h

# Solution: Switch to smaller model
./switch_model.sh  # Choose option 2 (7B model)
```

#### 2. Slow Response Times
```bash
# Check system resources
htop
nvidia-smi

# Solutions:
# 1. Enable GPU acceleration
# 2. Reduce model context size
# 3. Increase timeout values
```

#### 3. Ollama Service Issues
```bash
# Check Ollama status
systemctl status ollama

# Restart Ollama
sudo systemctl restart ollama

# Check Ollama logs
journalctl -u ollama -f
```

#### 4. Model Loading Issues
```bash
# Check available models
ollama list

# Pull model again
ollama pull qwen2.5-coder:7b

# Check model info
ollama show qwen2.5-coder:7b
```

## 📈 Performance Optimization

### GPU Optimization
```bash
# Set GPU optimization variables
export CUDA_VISIBLE_DEVICES=0
export OLLAMA_FLASH_ATTENTION=1
export OLLAMA_KV_CACHE_TYPE="q8_0"
export OLLAMA_NUM_PARALLEL=4
export OLLAMA_MAX_LOADED_MODELS=2
```

### Memory Optimization
```bash
# Reduce context size for lower memory usage
sed -i 's/OLLAMA_NUM_CTX=4096/OLLAMA_NUM_CTX=2048/' .env

# Use smaller model
sed -i 's/MODEL_NAME=qwen2.5-coder:14b/MODEL_NAME=qwen2.5-coder:7b/' .env
```

### Network Optimization
```bash
# Increase timeouts for slow networks
sed -i 's/REQUEST_TIMEOUT=60/REQUEST_TIMEOUT=300/' .env
sed -i 's/STREAM_TIMEOUT=600/STREAM_TIMEOUT=1800/' .env
```

## 🔒 Security Considerations

### API Security
```bash
# Add API key authentication (implement in app.py)
API_KEY=your-secret-api-key
```

### Rate Limiting
```python
# Add to app.py
from flask_limiter import Limiter
limiter = Limiter(app, key_func=get_remote_address)
```

### Input Validation
```python
# Sanitize inputs in explain endpoint
import bleach
code = bleach.clean(request.json.get('code', ''))
```

## 📱 Scaling Considerations

### Horizontal Scaling
- Use load balancer (Nginx/HAProxy)
- Multiple Ollama instances
- Redis for session management
- Database for caching

### Vertical Scaling
- More GPU memory
- Faster CPU
- More RAM
- SSD storage

## 🧪 Testing in Production

### Load Testing
```bash
# Install locust
pip install locust

# Run load test
locust -f load_test.py --host http://localhost:5000
```

### Monitoring Dashboard
```bash
# Install monitoring tools
pip install prometheus_client

# Add to app.py
from prometheus_client import Counter, Histogram, generate_latest
```

## 📞 Support & Maintenance

### Regular Maintenance Tasks
- [ ] Monitor system resources
- [ ] Check application logs
- [ ] Update models periodically
- [ ] Test backup procedures
- [ ] Review security updates

### Emergency Procedures
1. **Service Down**: Check logs and restart services
2. **High Resource Usage**: Switch to smaller model
3. **Model Issues**: Reload or switch models
4. **Network Issues**: Check firewall and proxy settings

## 🎯 Success Metrics

### Performance Metrics
- Response time < 5 seconds
- Uptime > 99.9%
- Error rate < 1%
- GPU utilization < 80%

### Quality Metrics
- User satisfaction score
- Explanation accuracy
- Feature completeness
- Documentation quality

## 📚 Additional Resources

- [Flask Production Deployment Guide](https://flask.palletsprojects.com/en/2.3.x/deploying/)
- [Ollama Production Setup](https://github.com/ollama/ollama)
- [Nginx Configuration Guide](https://nginx.org/en/docs/)
- [Gunicorn Documentation](https://gunicorn.org/)

---

**Congratulations! Your CODEWHISPER is now production-ready! 🎉**

Remember to:
1. Monitor system resources regularly
2. Keep backups of your configuration
3. Test the deployment thoroughly
4. Document any customizations you make

For support, check the troubleshooting section or run the monitoring scripts.
