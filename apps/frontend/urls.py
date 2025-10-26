from django.urls import path
from . import views

app_name = 'frontend'

urlpatterns = [
    path('', views.home_view, name='home'),
    path('dashboard/', views.dashboard_view, name='dashboard'),
    path('users/', views.users_view, name='users'),
    path('groups/', views.groups_view, name='groups'),
    path('permissions/', views.permissions_view, name='permissions'),
    path('audit-logs/', views.audit_logs_view, name='audit_logs'),
]
