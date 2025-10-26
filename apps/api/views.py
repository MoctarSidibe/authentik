from rest_framework import generics, status, permissions
from rest_framework.decorators import api_view, permission_classes
from rest_framework.response import Response
from rest_framework.authtoken.models import Token
from django.contrib.auth import login, logout
from django.utils.translation import gettext_lazy as _
from django_filters.rest_framework import DjangoFilterBackend
from rest_framework.filters import SearchFilter, OrderingFilter
from drf_spectacular.utils import extend_schema, OpenApiParameter
from drf_spectacular.types import OpenApiTypes

from apps.users.models import User
from apps.groups.models import Group
from apps.permissions.models import Permission, AuditLog
from .serializers import (
    UserSerializer, UserListSerializer, GroupSerializer, 
    PermissionSerializer, LoginSerializer, ChangePasswordSerializer,
    AuditLogSerializer
)


class UserListCreateView(generics.ListCreateAPIView):
    """
    Vue pour lister et créer des utilisateurs
    """
    queryset = User.objects.all()
    serializer_class = UserSerializer
    permission_classes = [permissions.IsAuthenticated]
    filter_backends = [DjangoFilterBackend, SearchFilter, OrderingFilter]
    filterset_fields = ['is_active', 'is_verified', 'is_staff']
    search_fields = ['username', 'email', 'first_name', 'last_name']
    ordering_fields = ['created_at', 'email', 'username']
    ordering = ['-created_at']
    
    def get_serializer_class(self):
        if self.request.method == 'GET':
            return UserListSerializer
        return UserSerializer


class UserDetailView(generics.RetrieveUpdateDestroyAPIView):
    """
    Vue pour récupérer, modifier et supprimer un utilisateur
    """
    queryset = User.objects.all()
    serializer_class = UserSerializer
    permission_classes = [permissions.IsAuthenticated]


class GroupListCreateView(generics.ListCreateAPIView):
    """
    Vue pour lister et créer des groupes
    """
    queryset = Group.objects.all()
    serializer_class = GroupSerializer
    permission_classes = [permissions.IsAuthenticated]
    filter_backends = [DjangoFilterBackend, SearchFilter, OrderingFilter]
    search_fields = ['name', 'description']
    ordering_fields = ['created_at', 'name']
    ordering = ['name']


class GroupDetailView(generics.RetrieveUpdateDestroyAPIView):
    """
    Vue pour récupérer, modifier et supprimer un groupe
    """
    queryset = Group.objects.all()
    serializer_class = GroupSerializer
    permission_classes = [permissions.IsAuthenticated]


class PermissionListCreateView(generics.ListCreateAPIView):
    """
    Vue pour lister et créer des permissions
    """
    queryset = Permission.objects.all()
    serializer_class = PermissionSerializer
    permission_classes = [permissions.IsAuthenticated]
    filter_backends = [DjangoFilterBackend, SearchFilter, OrderingFilter]
    search_fields = ['name', 'codename', 'description']
    ordering_fields = ['created_at', 'name']
    ordering = ['name']


class PermissionDetailView(generics.RetrieveUpdateDestroyAPIView):
    """
    Vue pour récupérer, modifier et supprimer une permission
    """
    queryset = Permission.objects.all()
    serializer_class = PermissionSerializer
    permission_classes = [permissions.IsAuthenticated]


class AuditLogListView(generics.ListAPIView):
    """
    Vue pour lister les journaux d'audit
    """
    queryset = AuditLog.objects.all()
    serializer_class = AuditLogSerializer
    permission_classes = [permissions.IsAuthenticated]
    filter_backends = [DjangoFilterBackend, SearchFilter, OrderingFilter]
    filterset_fields = ['action', 'user', 'resource']
    search_fields = ['user__email', 'resource', 'ip_address']
    ordering_fields = ['created_at']
    ordering = ['-created_at']


@extend_schema(
    summary="Connexion utilisateur",
    description="Authentifie un utilisateur et retourne un token d'accès",
    request=LoginSerializer,
    responses={
        200: {"description": "Connexion réussie"},
        400: {"description": "Données invalides"},
        401: {"description": "Identifiants invalides"}
    }
)
@api_view(['POST'])
@permission_classes([permissions.AllowAny])
def login_view(request):
    """
    Vue pour la connexion des utilisateurs
    """
    serializer = LoginSerializer(data=request.data)
    if serializer.is_valid():
        user = serializer.validated_data['user']
        login(request, user)
        
        # Créer ou récupérer le token
        token, created = Token.objects.get_or_create(user=user)
        
        # Enregistrer l'action dans le journal d'audit
        AuditLog.objects.create(
            user=user,
            action='login',
            resource='auth',
            ip_address=request.META.get('REMOTE_ADDR'),
            user_agent=request.META.get('HTTP_USER_AGENT', '')
        )
        
        return Response({
            'message': _('Connexion réussie'),
            'token': token.key,
            'user': UserSerializer(user).data
        }, status=status.HTTP_200_OK)
    
    return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)


@extend_schema(
    summary="Déconnexion utilisateur",
    description="Déconnecte l'utilisateur actuel",
    responses={
        200: {"description": "Déconnexion réussie"}
    }
)
@api_view(['POST'])
@permission_classes([permissions.IsAuthenticated])
def logout_view(request):
    """
    Vue pour la déconnexion des utilisateurs
    """
    # Enregistrer l'action dans le journal d'audit
    AuditLog.objects.create(
        user=request.user,
        action='logout',
        resource='auth',
        ip_address=request.META.get('REMOTE_ADDR'),
        user_agent=request.META.get('HTTP_USER_AGENT', '')
    )
    
    logout(request)
    return Response({'message': _('Déconnexion réussie')}, status=status.HTTP_200_OK)


@extend_schema(
    summary="Informations utilisateur actuel",
    description="Retourne les informations de l'utilisateur connecté",
    responses={
        200: UserSerializer,
        401: {"description": "Non authentifié"}
    }
)
@api_view(['GET'])
@permission_classes([permissions.IsAuthenticated])
def me_view(request):
    """
    Vue pour récupérer les informations de l'utilisateur connecté
    """
    serializer = UserSerializer(request.user)
    return Response(serializer.data)


@extend_schema(
    summary="Changer le mot de passe",
    description="Permet à l'utilisateur de changer son mot de passe",
    request=ChangePasswordSerializer,
    responses={
        200: {"description": "Mot de passe changé avec succès"},
        400: {"description": "Données invalides"}
    }
)
@api_view(['POST'])
@permission_classes([permissions.IsAuthenticated])
def change_password_view(request):
    """
    Vue pour changer le mot de passe
    """
    serializer = ChangePasswordSerializer(data=request.data, context={'request': request})
    if serializer.is_valid():
        user = request.user
        user.set_password(serializer.validated_data['new_password'])
        user.save()
        
        # Enregistrer l'action dans le journal d'audit
        AuditLog.objects.create(
            user=user,
            action='update',
            resource='password',
            ip_address=request.META.get('REMOTE_ADDR'),
            user_agent=request.META.get('HTTP_USER_AGENT', '')
        )
        
        return Response({'message': _('Mot de passe changé avec succès')}, status=status.HTTP_200_OK)
    
    return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
