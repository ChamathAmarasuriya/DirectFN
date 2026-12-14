#!/bin/sh
# script name postinstall-v6.3.6.sh
# version DFN-v6.3.6
# Original Author w.hiratha@directfn.com
# Copyright (c) DirectFN LTD
#
# Source function library.
. /etc/init.d/functions
# Check system as internet access else complain and exit.
echo -ne "Checking DNS connectivity..."
#rslt=`dig www.kernel.org | grep "ANSWER: "   | awk '{print $9}' | cut -c 1`
#if [ $rslt -ne 0  ]; then
#       echo " Looks good!"
#		sleep 1s
#else
#                echo  " Nope!"
#                echo " Fix the connectivity first!"
#                echo ""
#exit 1
#fi

#echo -ne "Checking NTP servers connectivity..."
#/usr/bin/chronyc sources > /dev/null 2>&1
#if [ $? -eq  0 ]; then
#        echo " Looks good!"
#		sleep 1s
#else
#		echo  " Nope!"
#		echo " Either ntp package not installed or fix the connectivity first!"
#		echo ""
#exit 1
#fi

system() {
# Create postinstall directory for backup original files
PSDIR=/root/postinstall
#test -d /root/postinstall || mkdir /root/postinstall
if ! test -d "${PSDIR}"
then
mkdir /root/postinstall
else
        echo "${PSDIR} is exists, maybe the script already executed"
        exit 1
#mv /root/postinstall /root/postinstall.`date +%s`
#mkdir /root/postinstall
fi
# Start of tune-ups should run only onces
# Flush iptables
/sbin/iptables -F
/sbin/iptables -Z
/sbin/iptables -X
#/sbin/service iptables save

#
echo "*        -    nproc          20000" > /etc/security/limits.d/90-nproc.conf || failure "Something's wrong while setting up nproc"

# Set the time zone and time
#echo " Setting up time zone (UTC) and the time"
#/bin/ln -sf /usr/share/zoneinfo/UTC /etc/localtime || failure "Something's wrong while setting up UTC"
#echo "  ... Done"

#echo " Setting up hardware clock"
#/sbin/hwclock -s
#echo "  ... Done"

# Set .bashrc of the root account
cat << EOF > /root/.bashrc
#############################################################
#  DFN Dedicated server specific root aliases and functions
#  written and managed by Direct FN SOC.  (soc@directfn.com)
#############################################################

#################################################
# interactive failsafes and general aliasing
#################################################
alias rm='rm -i'
alias cp='cp -i'
alias mv='mv -i'
alias grep='grep --color'

############################
# Source global definitions
############################
if [ -f /etc/bashrc ]; then
    . /etc/bashrc
fi

############################
# Important history hacks
############################
#how many lines to keep in the history FILE
export HISTFILESIZE=500000
#how many lines to keep in memory for this SESSION.
export HISTSIZE=200000
#how to make it oh so very pretty.
HISTTIMEFORMAT="(%m/%d/%y) %T "
export HISTTIMEFORMAT
#append the history for all terminals
shopt -s histappend
export PROMPT_COMMAND='history -a'

###########################
# give some terminal <3
###########################
#set check window resize
shopt -s checkwinsize

#######################
# vim defaults
#######################
alias vi=vim
export EDITOR=vim
#######################

export PS1="\[\033[33m\][\[\033[m\]\[\033[31m\]\u@\h\[\033[m\] \[\033[33m\]\W\[\033[m\]\[\033[33m\]]\[\033[m\] # "

EOF
# Set Kernel parameters to prevent certain kinds of attacks
/sbin/sysctl -N -p | grep kernel.exec-shield > /dev/null 2>&1
if [ $? = 0 ]; then
        echo "  Kenerl Parameter setup is skipped, maybe it is done"
else
        echo " Setting up Kernel parameters"
        echo "#-----Set Kernel Parameters-----#" >> ${PSDIR}/postinstall.log
        cp /etc/sysctl.conf ${PSDIR}/
cat << EOF >> /etc/sysctl.conf
net.ipv4.conf.all.rp_filter=1
net.ipv4.conf.all.accept_source_route=0
net.ipv4.conf.default.accept_source_route = 0
net.ipv4.icmp_echo_ignore_broadcasts=1
kernel.randomize_va_space=1
net.core.somaxconn=4096
net.core.rmem_max=16777216
net.core.wmem_max=16777216
net.ipv4.ip_local_port_range=1024 65535
net.ipv4.tcp_max_syn_backlog=8192
net.core.netdev_max_backlog=16384
net.core.rmem_max=16777216
net.core.wmem_max=16777216
net.ipv4.tcp_rmem=4096 87380 16777216
net.ipv4.tcp_wmem=4096 16384 16777216
net.ipv4.tcp_syncookies = 1
net.core.netdev_max_backlog=300000
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1
net.ipv4.tcp_timestamps=0
net.ipv4.ip_forward = 1
#
### IMPROVE SYSTEM MEMORY MANAGEMENT ###
#
# Increase size of file handles and inode cache
fs.file-max=2097152
# Do less swapping
vm.swappiness = 10
vm.dirty_ratio = 60
vm.dirty_background_ratio = 2
#
#### GENERAL NETWORK SECURITY OPTIONS ###
#
# Number of times SYNACKs for passive TCP connection.
net.ipv4.tcp_synack_retries = 2
# Protect Against TCP Time-Wait
net.ipv4.tcp_rfc1337 = 1
# Decrease the time default value for tcp_fin_timeout connection
net.ipv4.tcp_fin_timeout = 15
# Decrease the time default value for connections to keep alive
net.ipv4.tcp_keepalive_time = 300
net.ipv4.tcp_keepalive_probes = 5
net.ipv4.tcp_keepalive_intvl = 15
#
#### TUNING NETWORK PERFORMANCE ###
# Default Socket Receive Buffer
net.core.rmem_default = 31457280
# Default Socket Send Buffer
net.core.wmem_default = 31457280
# Increase the maximum amount of option memory buffers
net.core.optmem_max = 25165824
# Increase the maximum total buffer-space allocatable
# This is measured in units of pages (4096 bytes)
net.ipv4.tcp_mem = 4096 87380 16777216
net.ipv4.udp_mem = 4096 87380 16777216
# Increase the read-buffer space allocatable
#net.ipv4.tcp_rmem = 8192 87380 16777216
net.ipv4.udp_rmem_min = 16384
# Increase the write-buffer-space allocatable
#net.ipv4.tcp_wmem = 8192 65536 16777216
net.ipv4.udp_wmem_min = 16384
# Increase the tcp-time-wait buckets pool size to prevent simple DOS attacks
net.ipv4.tcp_max_tw_buckets = 1440000
net.ipv4.tcp_tw_reuse = 1
EOF
        /sbin/sysctl -p
        sleep 3s
		echo "  ... Done"
fi

# Change password hashing algorithm to SHA-512
echo "You must change root password now..."
echo " "
/usr/bin/passwd

# Set Limit security for directfn user
cat /etc/security/limits.conf | grep directfn > /dev/null 2>&1
if [ $? = 0 ]; then
        echo "  Set Limit security for directfn & root user is skipped, maybe it is done..."
else
        echo "#-----Set Limit security for directfn user-----#" >> ${PSDIR}/postinstall.log
        echo "Set Limit security for muabsher user..."
        cp /etc/security/limits.conf $PSDIR/
        echo "directfn        -    nofile          40000" >> /etc/security/limits.conf
        echo "root            -    nofile          40000" >> /etc/security/limits.conf
        echo "  ... Done"
fi
}

# System accounts shutdown
accounts(){
          if [  -f ${PSDIR}/group ]; then
              echo "Unwanted accounts deletion skipped, maybe it is done..."
          else
              echo "Unwanted accounts deletion..."
              echo "#-----Backing up pasword, shadow and group files-----#" >> ${PSDIR}/postinstall.log
              cp /etc/passwd /etc/shadow /etc/group $PSDIR/ || failure "Something's wrong in accounts"
              echo "#-----Removing System Accounts which do not need-----#" >> ${PSDIR}/postinstall.log
              for accounts in lp sync shutdown halt operator adm ftp;
              do /usr/sbin/userdel $accounts; done && success || failure "Something's wrong in accounts"
          fi

# Add Users
        echo "#-----Adding Directfn user named directfn-----#" >> ${PSDIR}/postinstall.log
/usr/bin/getent passwd directfn > /dev/null || \
	/usr/sbin/useradd -c "DirectFN App user" -u 1001 -p '$6$pm6jP2Gd$AB80SztOYiB99UNYRwUHBTm.4KpZO.3cW6HzM71MOPiuYq2Z9SCbMzH8pxam0lh89KTHJZk0G8zHJz2xaIKeX.' directfn

cat << EOF >> /home/directfn/.bashrc
#how to make it oh so very pretty.
HISTTIMEFORMAT="(%m/%d/%y) %T "
export HISTTIMEFORMAT
#append the history for all terminals
shopt -s histappend
export PROMPT_COMMAND='history -a'
# User specific aliases and functions
ulimit -n 40000
TMOUT=1800
export PS1="\[\033[01;34m\][\[\033[m\]\[\033[00;34m\]\u@\h\[\033[m\] \[\033[00;31m\]\W\[\033[m\]\[\033[01;34m\]]\[\033[m\] $ "
EOF
}

#Securing initab
inittab(){
          if [  -f ${PSDIR}/inittab ]; then
              echo "inittab configure skipped, maybe it is done..."
          else
        echo "Setting up inittab..."
        echo "#-----Backing up inittab file-----#" >> ${PSDIR}/postinstall.log
        cp /etc/inittab $PSDIR/ || failure "Something's wrong in initab"
        cat /etc/inittab | \
            sed 's/^ca/#ca/; s/^3/#3/; s/^4/#4/; s/^5/#5/; s/^6/#6/' > $PSDIR/inittab.post
            mv -f $PSDIR/inittab.post /etc/inittab || failure "Something's wrong in initab"
            /sbin/init q && success || failure "Something's wrong in inittab"
           fi
}

# Securing sshd-server - ssh lock-down
ssh(){
         if [  -f ${PSDIR}/sshd_config ]; then
              echo "SSH lock-down skpped, maybe it is done..."
         else
        echo "Securing SSH..."
      echo "#-----Backing up sshd_config file-----#" >> ${PSDIR}/postinstall-ssh.log
      cp /etc/ssh/sshd_config $PSDIR/ || failure "Something's wrong in ssh"
      cat /etc/ssh/sshd_config | \
            sed 's/#PermitRootLogin yes/PermitRootLogin no/;
                  s/#UseDNS yes/UseDNS no/;
                  s/#MaxAuthTries 6/MaxAuthTries 3/;
                  s/#LoginGraceTime 2m/LoginGraceTime 2m/;
                  s/GSSAPIAuthentication yes/GSSAPIAuthentication no/' > $PSDIR/sshd_config.post || failure "Something's wrong in ssh"
      echo "AllowUsers directfn" >> $PSDIR/sshd_config.post
      mv -f $PSDIR/sshd_config.post /etc/ssh/sshd_config && success || failure "Something's wrong in ssh"
         fi
}
# SELINUX Disable
selinux(){
         if [  -f ${PSDIR}/config.selinux ]; then
              echo "SELinux configure skpped, maybe it is done..."
         else
        echo "SELinux disabling..."
          echo "#-----Backing up selinux config file-----#" > ${PSDIR}/postinstall-selinux.log
          cp /etc/selinux/config $PSDIR/config.selinux || failure "Something's wrong in selinux"
          cat /etc/selinux/config | sed s/SELINUX=enforcing/SELINUX=disabled/ > $PSDIR/selinux.post || failure "Something's wrong in selinux"
          mv -f $PSDIR/selinux.post /etc/selinux/config && success || failure "Something's wrong in selinux"
          echo "#-----SELinux modified. Reboot required.-----#"
          fi
}
# MOTD
motd(){
version=`cat /etc/redhat-release| cut -d' ' -f1,2`

if [[ $version == "Red Hat"* ]];
then
        colour="red"
elif [[ $version == "CentOS"* ]];
then
        colour="blue"
fi

cat >/etc/motd <<EOF
`TERM=linux setterm -default -background $colour` ################################################################################## `TERM=linux setterm -default`
`TERM=linux setterm -default -background $colour` #             THIS SYSTEM IS FOR THE USE OF AUTHORIZED USERS ONLY                # `TERM=linux setterm -default`
`TERM=linux setterm -default -background $colour` #                                                                                # `TERM=linux setterm -default`
`TERM=linux setterm -default -background $colour` #             Individuals using this system without authority or in              # `TERM=linux setterm -default`
`TERM=linux setterm -default -background $colour` #             excess of their authority are subject to having all their          # `TERM=linux setterm -default`
`TERM=linux setterm -default -background $colour` #             activities on this system monitored and recorded or examined       # `TERM=linux setterm -default`
`TERM=linux setterm -default -background $colour` #             by any authorized person, including law enforcement, as            # `TERM=linux setterm -default`
`TERM=linux setterm -default -background $colour` #             system personnel deem appropriate.                                 # `TERM=linux setterm -default`
`TERM=linux setterm -default -background $colour` #                                                                                # `TERM=linux setterm -default`
`TERM=linux setterm -default -background $colour` #             In the course of monitoring individuals improperly using the       # `TERM=linux setterm -default`
`TERM=linux setterm -default -background $colour` #             system or in the course of system maintenance, the activities      # `TERM=linux setterm -default`
`TERM=linux setterm -default -background $colour` #             of authorized users may also be monitored and recorded. Any        # `TERM=linux setterm -default`
`TERM=linux setterm -default -background $colour` #             material so recorded may be disclosed as appropriate. Anyone       # `TERM=linux setterm -default`
`TERM=linux setterm -default -background $colour` #             using this system consents to these terms.                         # `TERM=linux setterm -default`
`TERM=linux setterm -default -background $colour` ################################################################################## `TERM=linux setterm -default`
`TERM=linux setterm -default ``TERM=linux setterm -default`
EOF

}

# Changing time zone
timezone() {
  echo "Changing timezone to UTC..."
    rm -f /etc/localtime
    /bin/ln /usr/share/zoneinfo/UTC /etc/localtime
}

chronyc() {
	echo "Configure chronyd under /etc/chrony.conf"  
}


# See how we were called.
case "$1" in
      accounts)
            accounts
            ;;
      users)
            users
            ;;
      inittab)
            inittab
            ;;
      ssh)
            ssh
            ;;
      selinux)
            selinux
            ;;
      motd)
            motd
            ;;
      timezone)
            timezone
            ;;
      chronyc)
            chronyc
            ;;
      all)
            system
            accounts
            users
            inittab
            ssh
            selinux
            motd
            timezone
            chronyc
            echo ""
            echo "      NOTE: Your system clock must be correct with UTC or country specific timezone "
            echo "      Please ensure that your time and date are correct on this system and make sure to sync with NTP server"
            echo ""
            echo "      Postinstalltion Complete!"
            ;;
      *)
            echo $"Usage: $0 {all|accounts|users|inittab|ssh|selinux|motd|timezone|chronyc}"
            exit 1
esac

exit 0
