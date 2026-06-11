from setuptools import find_packages, setup

package_name = 'my_flutter_pkg'

setup(
    name=package_name,
    version='0.0.0',
    packages=find_packages(exclude=['test']),
    data_files=[
        ('share/ament_index/resource_index/packages',
            ['resource/' + package_name]),
        ('share/' + package_name, ['package.xml']),
    ],
    install_requires=['setuptools'],
    zip_safe=True,
    maintainer='myw',
    maintainer_email='myw@todo.todo',
    description='TODO: Package description',
    license='TODO: License declaration',
    extras_require={
        'test': [
            'pytest',
        ],
    },
    entry_points={
        'console_scripts': [
            'save_location_node = my_flutter_pkg.save_location_node:main', # 위치를 저장하는 
            'send_goal_node = my_flutter_pkg.send_goal_node:main', # 저장된 위치로 이동하는 노드
        ],
    },
)
