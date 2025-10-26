from django.urls import path
from . import views

app_name = 'permissions'

urlpatterns = [
    path('', views.PermissionListCreateView.as_view(), name='permission-list'),
    path('<int:pk>/', views.PermissionDetailView.as_view(), name='permission-detail'),
    path('audit-logs/', views.AuditLogListView.as_view(), name='audit-log-list'),
]
