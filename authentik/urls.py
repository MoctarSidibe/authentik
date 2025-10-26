"""
URL configuration for authentik project.
"""

from django.contrib import admin
from django.urls import path, include
from django.conf import settings
from django.conf.urls.static import static
from drf_spectacular.views import SpectacularAPIView, SpectacularSwaggerView, SpectacularRedocView

urlpatterns = [
    # Admin
    path('admin/', admin.site.urls),
    
    # API Documentation
    path('api/schema/', SpectacularAPIView.as_view(), name='schema'),
    path('api/docs/', SpectacularSwaggerView.as_view(url_name='schema'), name='swagger-ui'),
    path('api/redoc/', SpectacularRedocView.as_view(url_name='schema'), name='redoc'),
    
    # API endpoints
    path('api/auth/', include('apps.api.urls.auth')),
    path('api/users/', include('apps.api.urls.users')),
    path('api/groups/', include('apps.api.urls.groups')),
    path('api/permissions/', include('apps.api.urls.permissions')),
    
    # OAuth2
    path('oauth/', include('oauth2_provider.urls', namespace='oauth2_provider')),
    
    # Django Allauth
    path('accounts/', include('allauth.urls')),
    
    # Frontend
    path('', include('apps.frontend.urls')),
]

# Serve media files in development
if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
    urlpatterns += static(settings.STATIC_URL, document_root=settings.STATIC_ROOT)
