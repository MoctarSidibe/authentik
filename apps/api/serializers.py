from rest_framework import serializers
from django.contrib.auth import authenticate
from django.contrib.auth.password_validation import validate_password
from django.utils.translation import gettext_lazy as _
from apps.users.models import User
from apps.groups.models import Group
from apps.permissions.models import Permission, AuditLog


class UserSerializer(serializers.ModelSerializer):
    """
    Sérialiseur pour les utilisateurs
    """
    password = serializers.CharField(write_only=True, validators=[validate_password])
    password_confirm = serializers.CharField(write_only=True)
    
    class Meta:
        model = User
        fields = [
            'id', 'username', 'email', 'first_name', 'last_name',
            'phone', 'avatar', 'is_active', 'is_verified', 'is_staff',
            'created_at', 'updated_at', 'password', 'password_confirm'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']
    
    def validate(self, attrs):
        if 'password' in attrs and 'password_confirm' in attrs:
            if attrs['password'] != attrs['password_confirm']:
                raise serializers.ValidationError(_("Les mots de passe ne correspondent pas."))
        return attrs
    
    def create(self, validated_data):
        validated_data.pop('password_confirm', None)
        password = validated_data.pop('password')
        user = User.objects.create_user(**validated_data)
        user.set_password(password)
        user.save()
        return user


class UserListSerializer(serializers.ModelSerializer):
    """
    Sérialiseur simplifié pour la liste des utilisateurs
    """
    class Meta:
        model = User
        fields = ['id', 'username', 'email', 'first_name', 'last_name', 'is_active', 'is_verified']


class GroupSerializer(serializers.ModelSerializer):
    """
    Sérialiseur pour les groupes
    """
    user_count = serializers.SerializerMethodField()
    
    class Meta:
        model = Group
        fields = ['id', 'name', 'description', 'user_count', 'created_at', 'updated_at']
        read_only_fields = ['id', 'created_at', 'updated_at']
    
    def get_user_count(self, obj):
        return obj.users.count()


class PermissionSerializer(serializers.ModelSerializer):
    """
    Sérialiseur pour les permissions
    """
    class Meta:
        model = Permission
        fields = ['id', 'name', 'codename', 'description', 'created_at', 'updated_at']
        read_only_fields = ['id', 'created_at', 'updated_at']


class LoginSerializer(serializers.Serializer):
    """
    Sérialiseur pour la connexion
    """
    email = serializers.EmailField()
    password = serializers.CharField()
    
    def validate(self, attrs):
        email = attrs.get('email')
        password = attrs.get('password')
        
        if email and password:
            user = authenticate(username=email, password=password)
            if not user:
                raise serializers.ValidationError(_('Identifiants invalides.'))
            if not user.is_active:
                raise serializers.ValidationError(_('Compte désactivé.'))
            attrs['user'] = user
        else:
            raise serializers.ValidationError(_('Email et mot de passe requis.'))
        
        return attrs


class ChangePasswordSerializer(serializers.Serializer):
    """
    Sérialiseur pour changer le mot de passe
    """
    old_password = serializers.CharField()
    new_password = serializers.CharField(validators=[validate_password])
    new_password_confirm = serializers.CharField()
    
    def validate(self, attrs):
        if attrs['new_password'] != attrs['new_password_confirm']:
            raise serializers.ValidationError(_("Les nouveaux mots de passe ne correspondent pas."))
        return attrs
    
    def validate_old_password(self, value):
        user = self.context['request'].user
        if not user.check_password(value):
            raise serializers.ValidationError(_("Ancien mot de passe incorrect."))
        return value


class AuditLogSerializer(serializers.ModelSerializer):
    """
    Sérialiseur pour les journaux d'audit
    """
    user_email = serializers.CharField(source='user.email', read_only=True)
    
    class Meta:
        model = AuditLog
        fields = ['id', 'user_email', 'action', 'resource', 'details', 'ip_address', 'user_agent', 'created_at']
        read_only_fields = ['id', 'created_at']
