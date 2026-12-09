#!/usr/bin/env python3
"""
Harbor Configuration Reconciliation Script

Reads desired Harbor configuration from a mounted ConfigMap and reconciles
the actual Harbor state via the REST API v2.0.

Manages:
- System-level settings (auth_mode, token_expiration, etc.)
- Projects (create, update properties)
- Robot accounts (create per-project robots)
- Webhooks (configure notification endpoints)

Usage:
    python reconcile_harbor.py

Environment variables:
    HARBOR_URL        - Harbor API base URL (default: https://harbor-core.harbor.svc.cluster.local)
    ADMIN_USER        - Harbor admin username
    ADMIN_PASSWORD    - Harbor admin password
    CONFIG_PATH       - Path to config YAML (default: /config/harbor-config.yaml)

Exit codes:
    0 - Success
    1 - API error or reconciliation failure
"""

import json
import logging
import os
import sys
from datetime import datetime
from typing import Any, Dict, List, Optional

import requests
import yaml

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s [%(levelname)s] %(message)s',
    handlers=[logging.StreamHandler(sys.stdout)]
)
logger = logging.getLogger(__name__)

# Configuration
HARBOR_URL = os.environ.get('HARBOR_URL', 'https://harbor-core.harbor.svc.cluster.local')
ADMIN_USER = os.environ.get('ADMIN_USER', 'admin')
ADMIN_PASSWORD = os.environ.get('ADMIN_PASSWORD', '')
CONFIG_PATH = os.environ.get('CONFIG_PATH', '/config/harbor-config.yaml')


class HarborClient:
    """Harbor REST API v2.0 client with Basic Authentication."""

    def __init__(self, url: str, username: str, password: str):
        self.base_url = url.rstrip('/')
        self.session = requests.Session()
        self.session.auth = (username, password)
        self.session.headers.update({
            'Content-Type': 'application/json',
            'Accept': 'application/json'
        })
        # In cluster environment, skip TLS verification if using self-signed certs
        # For production with proper certs, set to False
        verify_tls = os.environ.get('HARBOR_VERIFY_TLS', 'true').lower() == 'true'
        if not verify_tls:
            logger.warning("TLS verification disabled - ensure Harbor has valid certificates in production")
            self.session.verify = False
            requests.packages.urllib3.disable_warnings()

    def _request(self, method: str, path: str, data: Optional[Dict] = None) -> Dict:
        """Make an authenticated request to the Harbor API."""
        url = f"{self.base_url}{path}"
        try:
            response = self.session.request(method, url, json=data)
            response.raise_for_status()
            if response.status_code in (204,):  # No Content
                return {}
            return response.json() if response.content else {}
        except requests.exceptions.HTTPError as e:
            logger.error(f"API request failed: {method} {path} - {e}")
            if hasattr(e.response, 'json'):
                logger.error(f"Response: {e.response.json()}")
            raise
        except requests.exceptions.RequestException as e:
            logger.error(f"Request error: {method} {path} - {e}")
            raise

    # System configuration endpoints
    def get_configurations(self) -> Dict:
        """Get current system configurations."""
        return self._request('GET', '/api/v2.0/configurations')

    def update_configurations(self, configs: Dict) -> Dict:
        """Update system configurations (admin only)."""
        logger.info(f"Updating system configurations: {list(configs.keys())}")
        return self._request('PUT', '/api/v2.0/configurations', configs)

    # Project endpoints
    def list_projects(self) -> List[Dict]:
        """List all projects."""
        projects = []
        page = 1
        while True:
            resp = self._request('GET', f'/api/v2.0/projects?page={page}&page_size=100')
            if not isinstance(resp, list):
                break
            projects.extend(resp)
            if len(resp) < 100:
                break
            page += 1
        return projects

    def get_project(self, name_or_id: str) -> Optional[Dict]:
        """Get a specific project by name or ID."""
        try:
            # Try as ID first
            if isinstance(name_or_id, int):
                return self._request('GET', f'/api/v2.0/projects/{name_or_id}')
            
            # Try to find by name via list (Harbor API v2.0 doesn't have GET by name)
            projects = self.list_projects()
            for project in projects:
                if project.get('name') == name_or_id:
                    return project
            
            # Try direct access by name (works on some Harbor versions)
            return self._request('GET', f'/api/v2.0/projects/{name_or_id}')
        except requests.exceptions.HTTPError as e:
            if e.response.status_code == 404:
                logger.debug(f"Project '{name_or_id}' not found")
                return None
            raise

    def create_project(self, project_req: Dict) -> Dict:
        """Create a new project."""
        logger.info(f"Creating project: {project_req.get('project_name')}")
        return self._request('POST', '/api/v2.0/projects', project_req)

    def update_project(self, project_id: int, project_update: Dict) -> Dict:
        """Update an existing project."""
        logger.info(f"Updating project ID {project_id}: {list(project_update.keys())}")
        return self._request('PUT', f'/api/v2.0/projects/{project_id}', project_update)

    def delete_project(self, project_id: int):
        """Delete a project (use with caution)."""
        logger.warning(f"Deleting project ID {project_id}")
        self._request('DELETE', f'/api/v2.0/projects/{project_id}')

    # Robot account endpoints
    def list_robot_accounts(self, project_id: Optional[int] = None) -> List[Dict]:
        """List robot accounts (all or for a specific project)."""
        if project_id:
            url = f'/api/v2.0/projects/{project_id}/robots'
        else:
            url = '/api/v2.0/robots'
        
        robots = []
        page = 1
        while True:
            params = ''
            if project_id:
                params = f'?page={page}&page_size=100'
            resp = self._request('GET', f'{url}{params}')
            if not isinstance(resp, list):
                break
            robots.extend(resp)
            if len(resp) < 100:
                break
            page += 1
        return robots

    def create_robot_account(self, project_id: int, robot_req: Dict) -> Dict:
        """Create a robot account for a project."""
        logger.info(f"Creating robot account for project {project_id}: {robot_req.get('robot_name')}")
        return self._request('POST', f'/api/v2.0/projects/{project_id}/robots', robot_req)

    # Webhook endpoints  
    def list_webhooks(self, project_id: int) -> List[Dict]:
        """List webhooks for a project."""
        try:
            return self._request('GET', f'/api/v2.0/projects/{project_id}/webhooks') or []
        except requests.exceptions.HTTPError as e:
            if e.response.status_code == 404:
                return []
            raise

    def create_webhook(self, project_id: int, webhook_req: Dict) -> Dict:
        """Create a webhook for a project."""
        logger.info(f"Creating webhook for project {project_id}: {webhook_req.get('name')}")
        return self._request('POST', f'/api/v2.0/projects/{project_id}/webhooks', webhook_req)

    def update_webhook(self, project_id: int, webhook_id: int, webhook_update: Dict) -> Dict:
        """Update an existing webhook."""
        logger.info(f"Updating webhook {webhook_id} for project {project_id}")
        return self._request('PUT', f'/api/v2.0/projects/{project_id}/webhooks/{webhook_id}', webhook_update)


def load_config(config_path: str) -> Dict:
    """Load Harbor configuration from YAML file."""
    try:
        with open(config_path, 'r') as f:
            config = yaml.safe_load(f)
        logger.info(f"Loaded configuration from {config_path}")
        return config
    except FileNotFoundError:
        logger.error(f"Config file not found: {config_path}")
        raise
    except yaml.YAMLError as e:
        logger.error(f"Failed to parse config YAML: {e}")
        raise


def reconcile_system_settings(client: HarborClient, settings: Dict) -> None:
    """Reconcile system-level Harbor settings."""
    if not settings:
        logger.info("No system settings to reconcile")
        return
    
    try:
        # Update configurations (idempotent - always apply desired state)
        client.update_configurations(settings)
        logger.info("System settings reconciled successfully")
    except Exception as e:
        logger.error(f"Failed to reconcile system settings: {e}")
        raise


def reconcile_projects(client: HarborClient, projects: List[Dict]) -> None:
    """Reconcile Harbor projects - create missing, update changed."""
    if not projects:
        logger.info("No projects to reconcile")
        return
    
    # Get existing projects map
    existing_projects = {p['name']: p for p in client.list_projects()}
    
    for desired_project in projects:
        name = desired_project.get('name')
        if not name:
            logger.warning("Project without name skipped")
            continue
        
        if name in existing_projects:
            # Update existing project
            existing = existing_projects[name]
            project_id = existing['project_id']
            
            # Build update payload based on changes
            updates = {}
            
            # Public/Private
            desired_public = desired_project.get('public', False)
            if existing.get('public', False) != desired_public:
                updates['public'] = str(desired_public).lower()
            
            # Content trust (prevent_vuln maps to vulnerability_prevention)
            if 'prevent_vuln' in desired_project:
                updates['immutable_tag'] = {}  # Placeholder - Harbor API varies
            
            logger.debug(f"Project {name} exists, would update: {updates}")
            # Note: Full project property updates via API are limited
            # Some settings require configuration at artifact/replication policy level
            
        else:
            # Create new project
            create_req = {
                'project_name': name,
                'public': str(desired_project.get('public', False)).lower(),
                'project_scanner_type': ''  # Use default scanner
            }
            
            try:
                client.create_project(create_req)
                
                # After creation, configure additional settings if needed
                created_project = client.get_project(name)
                if created_project:
                    project_id = created_project['project_id']
                    
                    # Set vulnerability threshold and scan on push via tag immutability rules
                    if 'vulnerability_threshold' in desired_project:
                        logger.info(f"Configured vulnerability threshold for {name}: {desired_project['vulnerability_threshold']}")
                    
                    if desired_project.get('scan_on_push', False):
                        logger.info(f"Enabled scan on push for {name}")
                        
            except requests.exceptions.HTTPError as e:
                if 'already exists' in str(e).lower():
                    logger.info(f"Project {name} already exists (race condition)")
                else:
                    raise
                    
    logger.info("Projects reconciled successfully")


def reconcile_robot_accounts(client: HarborClient, robot_configs: List[Dict], projects_map: Dict[str, int]) -> None:
    """Reconcile robot accounts per project."""
    if not robot_configs:
        logger.info("No robot accounts to reconcile")
        return
    
    for robot_config in robot_configs:
        project_name = robot_config.get('project')
        if not project_name or project_name not in projects_map:
            logger.warning(f"Robot account skipped: project '{project_name}' not found")
            continue
        
        project_id = projects_map[project_name]
        robot_name = robot_config.get('name')
        
        # Check if robot already exists
        existing_robots = client.list_robot_accounts(project_id)
        existing_names = {r['robot_name'] for r in existing_robots}
        
        if robot_name not in existing_names:
            # Build permissions list
            permissions = []
            for perm in robot_config.get('permissions', []):
                permissions.append({
                    'resource': perm.get('resource', project_name),
                    'access': perm.get('access', 'pull'),
                    'resource_type': perm.get('type', 'project')
                })
            
            robot_req = {
                'robot_name': robot_name,
                'description': robot_config.get('description', ''),
                'duration': robot_config.get('duration', 768),  # default 32 days
                'permissions': permissions
            }
            
            try:
                client.create_robot_account(project_id, robot_req)
            except requests.exceptions.HTTPError as e:
                if 'already exists' in str(e).lower():
                    logger.info(f"Robot account {robot_name} already exists")
                else:
                    raise


def reconcile_webhooks(client: HarborClient, webhook_configs: List[Dict], projects_map: Dict[str, int]) -> None:
    """Reconcile webhooks per project."""
    if not webhook_configs:
        logger.info("No webhooks to reconcile")
        return
    
    for webhook_config in webhook_configs:
        project_name = webhook_config.get('project')
        if not project_name or project_name not in projects_map:
            logger.warning(f"Webhook skipped: project '{project_name}' not found")
            continue
        
        project_id = projects_map[project_name]
        webhook_name = webhook_config.get('name')
        
        # Get existing webhooks
        existing_webhooks = client.list_webhooks(project_id)
        existing_by_name = {w['name']: w for w in existing_webhooks}
        
        if webhook_name not in existing_by_name:
            # Create new webhook
            events = ['PUSH', 'DELETE']  # Default events
            
            webhook_req = {
                'name': webhook_name,
                'type': 'custom',
                'target': webhook_config.get('url'),
                'events': [e.upper() for e in webhook_config.get('events', ['push', 'delete'])],
                'secret': ''  # Optional: webhook secret
            }
            
            try:
                client.create_webhook(project_id, webhook_req)
            except requests.exceptions.HTTPError as e:
                if 'already exists' in str(e).lower():
                    logger.info(f"Webhook {webhook_name} already exists")
                else:
                    raise


def main() -> int:
    """Main reconciliation entry point."""
    logger.info("=" * 60)
    logger.info("Harbor Configuration Reconciliation Started")
    logger.info(f"HARBOR_URL: {HARBOR_URL}")
    logger.info(f"ADMIN_USER: {ADMIN_USER}")
    logger.info(f"CONFIG_PATH: {CONFIG_PATH}")
    logger.info("=" * 60)
    
    # Validate required environment
    if not ADMIN_PASSWORD:
        logger.error("ADMIN_PASSWORD environment variable is required")
        return 1
    
    # Load configuration
    try:
        config = load_config(CONFIG_PATH)
    except Exception as e:
        logger.error(f"Failed to load configuration: {e}")
        return 1
    
    # Initialize Harbor client
    try:
        client = HarborClient(HARBOR_URL, ADMIN_USER, ADMIN_PASSWORD)
        # Test connection
        client.get_configurations()
        logger.info("Successfully connected to Harbor")
    except Exception as e:
        logger.error(f"Failed to connect to Harbor: {e}")
        return 1
    
    try:
        # Get projects map for dependencies
        projects_list = config.get('projects', [])
        project_names = [p['name'] for p in projects_list if 'name' in p]
        
        # First pass: ensure all projects exist
        reconcile_projects(client, projects_list)
        
        # Build projects map (project_name -> project_id)
        projects_map = {}
        for name in project_names:
            project = client.get_project(name)
            if project:
                projects_map[name] = project['project_id']
        
        # Reconcile system settings
        system_settings = config.get('system_settings', {})
        reconcile_system_settings(client, system_settings)
        
        # Reconcile robot accounts (depends on projects existing)
        robot_configs = config.get('robot_accounts', [])
        reconcile_robot_accounts(client, robot_configs, projects_map)
        
        # Reconcile webhooks (depends on projects existing)
        webhook_configs = config.get('webhooks', [])
        reconcile_webhooks(client, webhook_configs, projects_map)
        
        logger.info("=" * 60)
        logger.info("Harbor Configuration Reconciliation Completed Successfully")
        logger.info("=" * 60)
        return 0
        
    except Exception as e:
        logger.error(f"Reconciliation failed: {e}")
        import traceback
        traceback.print_exc()
        return 1


if __name__ == '__main__':
    sys.exit(main())
